# frozen_string_literal: true

require "lutaml/model"

# Eagerly load the Lutaml::Model patch (disables reference store to avoid
# unbounded memory growth during bulk parsing, and adds a default +to_urn+
# implementation to every Serializable). This must apply before any Pubid
# code runs.
require "pubid/lutaml/no_store_registration"

# Uniform, static per-flavor prefix API (Pubid::<Flavor>.prefixes). Required
# before the flavor autoloads below so each flavor file can `extend` it and the
# central JOINT_PREFIXES constant is visible when its PREFIXES is defined.
require "pubid/prefixes_support"

# Per-Ractor memo storage for the gem's lazy class/module-level caches
# (issue #886). Required eagerly: the memo accessors call it from inside
# non-main Ractors, where an on-demand require/autoload cannot run.
require "pubid/ractor_support"

module Pubid
  autoload :Schema, "pubid/schema"
  autoload :Conformance, "pubid/conformance"
  autoload :Parg, "pubid/parg"
  autoload :Cli, "pubid/cli"
  # Upper bound on the length of an identifier string accepted by any +parse+
  # entry point. Real-world standards identifiers are well under 200 characters;
  # this limit exists purely to keep pathological, attacker-controlled inputs
  # away from the flavors' backtracking-capable normalization regexes
  # (CodeQL rb/polynomial-redos). The inline `.length` checks in every public
  # +parse+ method are recognized by CodeQL as a barrier that bounds the input
  # before it can reach those regexes. Ruby 3.2+ already memoizes the flagged
  # regexes to linear time, so this guard is defense-in-depth, not a fix for a
  # live exploit; it must therefore never reject a legitimate identifier.
  MAX_INPUT_LENGTH = 1000

  # Raised (as an ArgumentError) when an input string exceeds MAX_INPUT_LENGTH.
  INPUT_TOO_LONG_MESSAGE =
    Pubid::RactorSupport.shareable_value("identifier string exceeds maximum length of #{MAX_INPUT_LENGTH} characters")

  # Raised (as an ArgumentError) when +parse+ gets something that is not a
  # String. Without this check the input reaches +.length+ and the caller gets a
  # NoMethodError ("undefined method 'length' for nil"), a Ruby internal error
  # that says nothing about the identifier contract. Every public +parse+ entry
  # point rejects a non-String before it measures the length.
  INPUT_NOT_A_STRING_MESSAGE = "identifier must be a String"

  # Raised when an input string cannot be read as UTF-8.
  INPUT_INVALID_ENCODING_MESSAGE = "input string has invalid encoding"

  # Encodings whose strings are read as raw bytes: their bytes are taken as
  # UTF-8 without a conversion.
  BYTE_ENCODINGS = [Encoding::UTF_8, Encoding::BINARY,
                    Encoding::US_ASCII].freeze

  # Return +string+ as a valid UTF-8 string, or raise a pubid error
  # (issue #670). Invalid encoding is bad input, not a grammar failure:
  # without this step the detectors, the normalization regexes and the
  # parser raise raw `ArgumentError` (invalid byte sequence), `EncodingError`
  # or `Encoding::CompatibilityError`, which are outside the {Errors::Error}
  # marker.
  #
  # A UTF-8, binary or US-ASCII string is read as UTF-8 bytes, so ".b" of
  # ASCII text passes and a stray high byte does not. A string labelled with
  # another encoding (ISO-8859-1, Windows-1252, UTF-16LE …) is converted, so
  # a valid "café" in Latin-1 parses as it does in UTF-8. A valid UTF-8
  # string comes back as the same object.
  #
  # Every public +parse+ entry point assigns the result after its inline
  # length guard. The length guard stays inline because it is the CodeQL
  # barrier; this step is not one, so it can be a shared method.
  #
  # @param string [String]
  # @param error_class [Class] the pubid error to raise
  # @return [String] a valid UTF-8 string
  # @raise [Errors::InvalidInputError] (or +error_class+) when the string
  #   cannot be read as UTF-8
  def self.utf8_input(string, error_class = Errors::InvalidInputError)
    utf8 = if BYTE_ENCODINGS.include?(string.encoding)
             utf8_bytes(string)
           else
             string.encode(Encoding::UTF_8)
           end
    return utf8 if utf8.valid_encoding?

    raise error_class, INPUT_INVALID_ENCODING_MESSAGE
  rescue EncodingError
    raise error_class, INPUT_INVALID_ENCODING_MESSAGE
  end

  # The bytes of +string+ labelled UTF-8 (the same object when they are).
  def self.utf8_bytes(string)
    return string if string.encoding == Encoding::UTF_8

    string.dup.force_encoding(Encoding::UTF_8)
  end
  private_class_method :utf8_bytes

  # Registry for tracking all loaded flavors
  class Registry
    @flavors = {}
    # Shareable snapshot of @flavors for non-main Ractors (a class-level
    # Hash cannot be read there — Ractor::IsolationError). Republished
    # on every main-Ractor mutation; a non-main Ractor reads it (plus its
    # own registrations in its Ractor-local store).
    @flavors_snapshot = {}.freeze
    # Ractor-local slot for a non-main Ractor's own registrations.
    FLAVORS_SLOT = :pubid_registry_flavors

    class << self
      # The registered flavors, always key-sorted and frozen. Sorted so
      # no behavior can observe registration (= module load) order -
      # hosts autoload flavor modules in any order, and order-dependent
      # iteration once routed the same identifier to different flavors
      # per process. Frozen so the raw table is not public mutable
      # state; #register is the only mutator.
      # @return [Hash{String => Module}]
      def flavors
        flavors_table.sort.to_h.freeze
      end

      # Register a flavor with the registry
      # @param name [String, Symbol] Flavor name (e.g., :iso, :iec)
      # @param flavor_module [Module] The flavor module (e.g., Pubid::Iso)
      def register(name, flavor_module)
        writable_flavors_table[name.to_s.downcase] = flavor_module
        publish_flavors_snapshot! if Pubid::RactorSupport.main_ractor?
      end

      # Remove a flavor registration. Tests that register probe flavors
      # MUST unregister them: registry-driven specs enumerate every
      # registered flavor, so a leaked probe fails them for everyone
      # else in the process.
      # @param name [String, Symbol] Flavor name
      def unregister(name)
        writable_flavors_table.delete(name.to_s.downcase)
        publish_flavors_snapshot! if Pubid::RactorSupport.main_ractor?
      end

      # Get all registered flavor names
      # @return [Array<String>] Array of flavor names
      def flavor_names
        flavors_table.keys.sort
      end

      # Get flavor module by name
      # @param name [String, Symbol] Flavor name
      # @return [Module, nil] The flavor module or nil if not found
      def get(name)
        flavors_table[name.to_s.downcase]
      end

      # The canonical registered name of a module that may be registered
      # under aliases (CenCenelec registers both cen_cenelec and cen).
      # Canonical = the name the module's own prefix table is keyed by,
      # so the answer cannot depend on registration or iteration order.
      # @param flavor_module [Module]
      # @return [String, nil]
      def canonical_name(flavor_module)
        table = flavors_table
        if flavor_module.singleton_class.method_defined?(:prefix_flavor_key)
          key = flavor_module.prefix_flavor_key.to_s
          return key if table[key] == flavor_module
        end
        table.key(flavor_module)
      end

      # Check if a flavor is registered
      # @param name [String, Symbol] Flavor name
      # @return [Boolean]
      def registered?(name)
        flavors_table.key?(name.to_s.downcase)
      end

      # Parse an identifier without naming its flavor.
      #
      # The pubid 1.x entry point, kept because consumers still call it —
      # isodoc's +std_docid_semantic_parse+ among them. It delegates to
      # {Pubid.parse}; it is not a second implementation.
      #
      # @param string [String] the identifier string
      # @return [Pubid::Identifier]
      # @raise [Pubid::Errors::ParseError] when no flavor can parse it
      def parse(string, **opts)
        Pubid.parse(string, **opts)
      end

      # Build an identifier from its hash without naming its flavor.
      # It delegates to {Pubid.from_hash}, as {parse} delegates to
      # {Pubid.parse}.
      #
      # @param data [Hash] an identifier hash
      # @return [Pubid::Identifier]
      # @raise [Pubid::Errors::InvalidInputError] see {Pubid.from_hash}
      def from_hash(data)
        Pubid.from_hash(data)
      end

      private

      # The flavor table this Ractor reads: the live table on the main
      # Ractor; elsewhere the shareable snapshot (plus any registration
      # this Ractor made itself, in its Ractor-local store).
      def flavors_table
        return @flavors if Pubid::RactorSupport.main_ractor?

        ::Ractor.current[FLAVORS_SLOT] || @flavors_snapshot
      end

      def writable_flavors_table
        return @flavors if Pubid::RactorSupport.main_ractor?

        ::Ractor.current[FLAVORS_SLOT] ||= @flavors_snapshot.dup
      end

      def publish_flavors_snapshot!
        @flavors_snapshot = ::Ractor.make_shareable(@flavors.dup)
      end
    end
  end

  # Canonical joint / co-publication leading tokens, sourced at boot from
  # schema/core/joint_prefixes.yaml - the single source of truth. Injected
  # symmetrically into every participating flavor's +prefixes+ (see
  # {PrefixesSupport}) so co-publication symmetry can never drift. Keyed by
  # {PrefixesSupport#prefix_flavor_key}.
  JOINT_PREFIXES = Pubid::RactorSupport.shareable_value(Schema::Loader.joint_prefixes_map
    .transform_keys(&:to_sym).freeze)

  autoload :Errors, "pubid/errors"
  autoload :Diagnostics, "pubid/diagnostics"
  autoload :Parser, "pubid/parser"
  autoload :Components, "pubid/components"
  autoload :LegacyTreeValue, "pubid/legacy_tree_value"
  autoload :BundledIdentifier, "pubid/bundled_identifier"
  autoload :AllParts, "pubid/all_parts"
  autoload :AllPartsIdentifier, "pubid/all_parts_identifier"
  autoload :Identifier, "pubid/identifier"
  autoload :SubsetMatch, "pubid/subset_match"
  autoload :EqualityIgnored, "pubid/equality_ignored"
  autoload :IdentifierMetadata, "pubid/identifier_metadata"
  autoload :Rendering, "pubid/rendering"
  autoload :Renderers, "pubid/renderers"
  autoload :FormatDetector, "pubid/format_detector"
  autoload :FormatRegistry, "pubid/format_registry"

  autoload :UrnGenerator, "pubid/urn_generator/base"
  autoload :UrnParser, "pubid/urn_parser"
  autoload :Builder, "pubid/builder/base"
  autoload :Utils, "pubid/utils"
  autoload :Version, "pubid/version"
  autoload :Core, "pubid/core"
  autoload :TypeResolver, "pubid/type_resolver"
  autoload :PubidUrn, "pubid/pubid_urn"


  # Require all flavor modules
  autoload :Adobe, "pubid/adobe"
  # AIA (pubid#936): the National Aerospace Standards program and the AIA
  # publications. Its NAS/NASM/NA/MS series tokens are leading prefixes, so
  # "NAS 1149" and "MS 24665" route here instead of falling into the GB
  # grammar's acronym-shaped publisher_code.
  autoload :Aia, "pubid/aia"
  autoload :Amca, "pubid/amca"
  autoload :Ansi, "pubid/ansi"
  autoload :Api, "pubid/api"
  autoload :Arxiv, "pubid/arxiv"
  # ASD-STAN (pubid#935): the prEN/EN/TR faces, the S-Series of IPS
  # specifications, ASD-STE100 and the SMS series.
  autoload :AsdStan, "pubid/asd_stan"
  autoload :Ashrae, "pubid/ashrae"
  autoload :Asme, "pubid/asme"
  autoload :Doi, "pubid/doi"
  # The PFS-compiled dev alias of doi (pubid/pubid#706): registered
  # beside the coded flavor, never routed by Pubid.parse (registry keys
  # sort "doi" first).
  autoload :DoiPfs, "pubid/doi_pfs"
  autoload :Easc, "pubid/easc"
  autoload :Astm, "pubid/astm"
  autoload :Bipm, "pubid/bipm"
  autoload :Bsi, "pubid/bsi"
  # The PFS-compiled module-composition surface of bsi (pubid/pubid#706
  # §4): the first module-composition proof flavor — the BS face composed
  # from the module library (national.prefix + en.overlay over the
  # adopted ISO/IEC inners), measured against the coded flavor over the
  # bsi corpus (spec/pubid/bsi_pfs/parity_spec.rb's ledger).
  autoload :BsiPfs, "pubid/bsi_pfs"
  autoload :Bsh, "pubid/bsh"
  autoload :Calconnect, "pubid/calconnect"
  # The PFS-compiled dev alias of calconnect (pubid/pubid#706 §8): the
  # acceptance port, registered beside the coded flavor, never routed by
  # Pubid.parse (registry keys sort the coded key first).
  autoload :CalconnectPfs, "pubid/calconnect_pfs"
  # The PFS-compiled module-composition surface of cen_cenelec
  # (pubid/pubid#706 §4): the EN face composed from the module library —
  # the measured boundary of what the modules absorb
  # (spec/pubid/cen_pfs/parity_spec.rb's ledger).
  autoload :CenPfs, "pubid/cen_pfs"
  autoload :Ccsds, "pubid/ccsds"
  autoload :CenCenelec, "pubid/cen_cenelec"
  autoload :Cie, "pubid/cie"
  autoload :Csa, "pubid/csa"
  autoload :Ecma, "pubid/ecma"
  autoload :Etsi, "pubid/etsi"
  # The PFS-compiled dev alias of etsi (pubid/pubid#706): registered
  # beside the coded flavor, never routed by Pubid.parse (registry keys
  # sort "etsi" first).
  autoload :EtsiPfs, "pubid/etsi_pfs"
  autoload :Eu, "pubid/eu"
  autoload :Evs, "pubid/evs"
  autoload :Gost, "pubid/gost"
  autoload :Gb, "pubid/gb"
  autoload :Idf, "pubid/idf"
  autoload :Iec, "pubid/iec"
  autoload :Ieee, "pubid/ieee"
  autoload :Ietf, "pubid/ietf"
  autoload :Isbn, "pubid/isbn"
  autoload :Iala, "pubid/iala"
  autoload :Iana, "pubid/iana"
  autoload :Iho, "pubid/iho"
  autoload :Iso, "pubid/iso"
  autoload :Itu, "pubid/itu"
  autoload :Jcgm, "pubid/jcgm"
  autoload :Jis, "pubid/jis"
  autoload :Nema, "pubid/nema"
  autoload :Aami, "pubid/aami"
  autoload :Ul, "pubid/ul"
  autoload :Nist, "pubid/nist"
  autoload :Niso, "pubid/niso"
  autoload :Oasis, "pubid/oasis"
  autoload :Ogc, "pubid/ogc"
  autoload :Oiml, "pubid/oiml"
  autoload :Omg, "pubid/omg"
  autoload :Plateau, "pubid/plateau"
  autoload :Export, "pubid/export"
  autoload :Sae, "pubid/sae"
  autoload :Tgpp, "pubid/tgpp"
  autoload :Un, "pubid/un"
  autoload :Wmo, "pubid/wmo"
  autoload :Xsf, "pubid/xsf"
  autoload :W3c, "pubid/w3c"

  # Format infrastructure (loaded eagerly so Pubid::Renderers / Pubid::Parsers are always available)
  require "pubid/renderers/base"
  require "pubid/renderers/mr_string"
  require "pubid/renderers/urn"
  require "pubid/parsers/base"
  require "pubid/parsers/mr_string"
  require "pubid/parsers/urn"

  # Initialize global format registry
  Identifier.format_registry = FormatRegistry.new
  Identifier.format_registry.register(:human, renderer: Renderers::HumanReadable)
  Identifier.format_registry.register(:mr_string, renderer: Renderers::MrString)
  Identifier.format_registry.register(:urn, renderer: Renderers::Urn,
                                       parser: Parsers::Urn)

  # Precono provider API: the frozen pubid profile fragment and its declared
  # channels. A host aggregates them into a Precono::Registry.
  def self.precono_profile
    Diagnostics.profile
  end

  def self.precono_channels
    Diagnostics.channels
  end

  # Unified parse entry point with auto-detection
  #
  # A human-readable string is routed to its owning flavor by leading prefix
  # token, using the {prefix_flavors} table. This restores the pubid 1.x
  # +Pubid::Registry.parse+ capability, which isodoc still calls; before it,
  # this method raised +No flavor specified+ for every human-readable string,
  # so a reference whose flavor the caller did not already know could not be
  # parsed at all.
  #
  # @param string [String] The identifier string to parse
  # @param format [Symbol] :auto, :human, :mr_string, or :urn
  # @return [Identifier] The parsed identifier
  # @raise [ArgumentError] for a non-String, or one over {MAX_INPUT_LENGTH}
  #   (as {Errors::InvalidInputError}, which is one)
  # @raise [Pubid::Errors::ParseError] when no flavor can parse the string — the
  #   class every flavor's own +parse+ raises (see the parse-failure contract)
  def self.parse(string, format: :auto)
    unless string.is_a?(String)
      raise Pubid::Errors::InvalidInputError,
            Pubid::INPUT_NOT_A_STRING_MESSAGE
    end
    if string.length > MAX_INPUT_LENGTH
      raise Pubid::Errors::InvalidInputError,
            Pubid::INPUT_TOO_LONG_MESSAGE
    end
    string = utf8_input(string)

    format = FormatDetector.detect(string) if format == :auto
    detected_format = format

    result = parse_as_format(string, format)
    log_parse(detected_format, string)
    result
  end

  # Dispatch +string+ to the parser for the already-detected +format+.
  # @param string [String] a validated UTF-8 identifier string
  # @param format [Symbol] :human, :mr_string, or :urn
  # @return [Identifier]
  # @api private
  def self.parse_as_format(string, format)
    case format
    when :mr_string
      # The MR detector is a shape heuristic (`/\A[A-Z]{2,}[.-]/`), and some
      # human-readable identifiers have that shape — "ITU-T G.711" is the
      # standing example. Fall through to prefix routing when the MR parse
      # fails, rather than reporting an MR error for a string that was never
      # an MR string. A genuine MR failure still surfaces, from the second
      # attempt, as Pubid::Errors::ParseError.
      #
      # Narrow, for the reason spelled out on {parse_by_prefix}: only a parse
      # failure means "wrong shape". Anything else is a defect and propagates.
      begin
        Parsers::MrString.parse(string)
      rescue Pubid::Errors::ParseError
        parse_by_prefix(string)
      end
    when :urn
      parse_urn(string)
    else
      parse_by_prefix(string)
    end
  end

  # Emit the Precono telemetry event for a completed parse.
  # @api private
  def self.log_parse(format, string)
    Diagnostics.log(
      "pubid.parse",
      level: "info",
      message: "Parsed publication identifier",
      attributes: {
        "format" => format.to_s,
        "input_length" => string.length,
      },
    )
  end
  private_class_method :parse_as_format, :log_parse

  # Parse an identifier URN, detecting the flavor from the URN namespace
  # and delegating to the flavor's UrnParser. This is also the :urn
  # format's parse side (Parsers::Urn), which the Lutaml FormatRegistry
  # mirror exposes as Identifier.from_urn.
  #
  # @param string [String] the URN
  # @return [Identifier] the parsed identifier
  # @raise [Pubid::Errors::InvalidInputError] for a non-String
  #
  # A pubid-scheme URN ("urn:pubid:…", see {PubidUrn}) is decoded by the
  # shared codec; every other namespace goes to its flavor's UrnParser.
  # Every decode failure on this surface is a pubid error (issue #670): an
  # empty string, a missing or unknown namespace, invalid encoding, and a
  # URN a flavor's parser rejects all raise {Errors::UrnParseError} — the
  # raw `ArgumentError` the detection and the flavor parsers raise is the
  # wrapped failure's cause, never the raised class.
  def self.parse_urn(string)
    unless string.is_a?(String)
      raise Pubid::Errors::InvalidInputError,
            Pubid::INPUT_NOT_A_STRING_MESSAGE
    end
    string = utf8_input(string, Errors::UrnParseError)
    eager_load_flavors!
    return PubidUrn.parse(string) if PubidUrn.pubid_urn?(string)

    flavor = detect_flavor_from_urn(string)
    flavor_module = Registry.get(flavor)
    unless flavor_module
      raise Errors::UrnParseError,
            "unknown URN namespace: #{flavor.inspect} (in #{string.inspect})"
    end

    urn_parser = flavor_module.const_get(:UrnParser)
    urn_parser.parse(string)
  rescue Errors::Error
    raise
  rescue StandardError => e
    raise Errors::UrnParseError,
          "URN #{string.inspect} does not parse as #{flavor.inspect}: #{e.message}",
          cause: e
  end

  # The slug form (relaton#441): the pubid-scheme URN of +source+ in
  # HTTP-path clothes — "/"-joined segments after the "urn:pubid:"
  # prefix ("iso/is/9001/year-2015"). Bijective with
  # {PubidUrn.from_slug}.
  #
  # @param source [Identifier, String] an identifier or its pubid-scheme URN
  # @return [String]
  def self.to_slug(source)
    PubidUrn.to_slug(source)
  end

  # Parse a slug (see {PubidUrn.from_slug}).
  #
  # @param string [String] the slug
  # @return [Identifier]
  def self.from_slug(string)
    eager_load_flavors!
    PubidUrn.from_slug(string)
  end

  # Parse a pubid-scheme URN, and only that: an official URN such as
  # "urn:iso:std:…" raises. For a consumer that takes a slug and must not
  # accept a lossy official URN by mistake (relaton/relaton#441).
  #
  # @param string [String] a "urn:pubid:…" URN
  # @return [Identifier]
  # @raise [Pubid::Errors::UrnParseError]
  def self.parse_pubid_urn(string)
    eager_load_flavors!
    PubidUrn.parse(string)
  end

  # Build an identifier from its serialized hash, without naming its flavor —
  # the hash counterpart of {parse}.
  #
  # The hash is what {Identifier#to_hash} emits, and what a relaton-data
  # +index-v2.yaml+ row stores under +:id+. Its +_type+ key
  # ("pubid:<flavor>:<type>") names the concrete class, so no prefix guessing
  # is necessary. The class is resolved by {TypeResolver}, and the class's own
  # +from_hash+ does the rest, nested identifiers of other flavors included.
  #
  # @example
  #   Pubid.from_hash("_type" => "pubid:iso:international-standard",
  #                   "number" => "9001", "year" => "2015").to_s
  #   # => "ISO 9001:2015"
  #
  # @param data [Hash] an identifier hash. String and Symbol keys are both
  #   accepted.
  # @return [Identifier] an instance of the class that +_type+ names
  # @raise [Pubid::Errors::InvalidInputError] when +data+ is not a Hash, has no
  #   +_type+, or has a +_type+ that no registered flavor defines. These are
  #   the only failures it translates: once +_type+ names a class, an error
  #   from that class's own +from_hash+ (a malformed field, or a bad +_type+
  #   in a NESTED hash) propagates unchanged, so a flavor defect is not
  #   disguised as bad input.
  def self.from_hash(data)
    unless data.is_a?(Hash)
      raise Pubid::Errors::InvalidInputError,
            "identifier data must be a Hash, got #{data.class}"
    end

    identifier_class_for(data).from_hash(data)
  end

  # The concrete class that the +_type+ of +data+ names.
  #
  # @param data [Hash] an identifier hash
  # @return [Class<Identifier>]
  # @raise [Pubid::Errors::InvalidInputError] no +_type+, or an unknown one
  # @api private
  def self.identifier_class_for(data)
    type = data["_type"] || data[:_type]
    unless type
      raise Pubid::Errors::InvalidInputError,
            "identifier hash has no _type key: #{data.inspect[0, 200]}"
    end

    TypeResolver.resolve(type) ||
      raise(Pubid::Errors::InvalidInputError,
            "unknown identifier _type: #{type.inspect}")
  end
  private_class_method :identifier_class_for

  # Route a human-readable identifier to its flavor by leading prefix token.
  #
  # Three passes, widening each time — the pubid 1.x +Registry.parse+ shape:
  #
  #   1. flavors owning the longest matching prefix ("ISO/IEC" before "ISO")
  #   2. every other flavor, in registry order
  #
  # A longest-match-first order matters because prefixes nest: "ISO/IEC 2131"
  # must not be handed to the flavor that merely owns "ISO".
  #
  # Pass 2 is pruned to the flavors the input is not known to be incompatible
  # with (issue #803): a flavor whose grammar cannot accept +string+ is
  # dropped from the walk, and each dropped parser is one fewer failed parse
  # whose record the dispatch would otherwise carry to the end. The prune is
  # a FILTER over the existing order — it drops entries and never adds or
  # reorders one, so every surviving flavor is tried exactly where the full
  # dispatch would have tried it. It applies only when +string+ HAS a
  # declared leading prefix ({candidates_by_prefix} non-empty): a string no
  # prefix owns keeps the full walk, because the corpus showed flavors
  # accepting leading tokens their prefix tables never declared there (BSI
  # committee documents, standalone amendments, CEN/EVS stage prefixes, IALA
  # specification numbers — see {dispatch_candidates}). Within a pruned
  # walk, a flavor is dropped only when both:
  #
  #   * it declares prefix tokens AND its grammar accepts unprefixed input
  #     under no declared prefix (see {accepts_bare?}) — never dropped, and
  #   * none of its declared prefix tokens occurs anywhere in +string+ at a
  #     token-start position ({prefix_token_occurs?}) — not only as the
  #     leading token: a co-published tail counts ("API 579-2 /ASME …" stays
  #     compatible with the asme flavor because ASME occurs after the slash,
  #     and "ISO/ASTMTR52905-EB" stays compatible with astm because ASTM
  #     occurs there even glued to the type token). Per the dual-perspective
  #     law each flavor's prefix list already carries the co-publisher faces
  #     ({Pubid::JOINT_PREFIXES}), so the occurrence test over that one list
  #     covers the joint forms too.
  #
  # Every flavor the prune keeps was tried anyway, so no accepted/rejected
  # row can move (proven over the full testsuite corpus: 0 digest deltas —
  # see PR #804). Ambiguous prefixes, no-owner strings and bare forms walk
  # the survivors of their own prune, still in the full dispatch order.
  #
  # @param string [String] a human-readable identifier
  # @return [Identifier]
  # @raise [Pubid::Errors::ParseError] when no flavor accepts the string
  # @api private
  def self.parse_by_prefix(string)
    eager_load_flavors!

    first_error = nil
    fallback = nil

    prefix_owners = candidates_by_prefix(string)

    each_dispatch_candidate(string, prefix_owners).each do |mod|
      # An umbrella flavor (ANSI) also parses the joint prefix of a
      # co-publisher that has its own flavor; that flavor's parse wins.
      # Only as a prefix owner: in the exhaustive pass the umbrella is one
      # flavor among the others, and stopping there would skip the rest.
      if fallback && routing_umbrella?(mod) && prefix_owners.include?(mod)
        return fallback
      end

      begin
        parsed = mod.parse(string)
      rescue Pubid::Errors::ParseError => e
        # ONLY a parse failure means "not this flavor's identifier". Every
        # other exception is a defect in that flavor and must propagate.
        #
        # A blanket `rescue StandardError` here would swallow exactly the
        # `ArgumentError: unknown attribute…` that the constructor contract on
        # `Identifier` now raises — the error that turned three silent
        # data-loss bugs (CIE `s_prefix`, IEEE `adopted_identifier`,
        # IEEE `csa_identifier`) into visible ones. Catching it one layer up
        # would hand it straight back its disguise: a real builder bug in any
        # flavor would read as "this string is not an identifier".
        #
        # Only the record is kept, never the error object: the engine chains
        # its own failure as the Ruby cause, and that chain — Source, pools,
        # cause tree — pins the subject for as long as the dispatch lives
        # (issue #803). The message/input/flavor strings and the failure
        # position as an Integer are all the raise at the end needs.
        first_error ||= DispatchFailure.from(e, string)
        next
      end

      # An exact round trip is the strongest evidence the string belongs to
      # this flavor. It matters because some grammars accept anything by
      # design — adobe and iana take any slug — so without it the first such
      # flavor in registry order claims every unclaimed string and invents
      # structure that was not in the input. Same test isodoc applies before
      # it will annotate a parsed id.
      rendered = parsed.to_s
      return parsed if rendered == string

      # A prefix owner may spell the same identifier with ASCII "-" where the
      # input used a typographic dash (U+2010–U+2015, U+2212). Treat that as
      # an owner round trip and stop: the remaining dispatch candidates can
      # only search for a byte-exact parse, which for such an input means
      # parsing every bare-accepting flavor just to reject it.
      if prefix_owners.include?(mod) &&
          dash_equivalent?(rendered, string)
        return parsed
      end

      # A non-exact parse is still usable, but only from a flavor with an
      # actual claim on the string — several flavors legitimately normalise
      # on render, so the round trip is a preference, not a requirement (OGC
      # prints `06-121r9` for `OGC 06-121r9`, and 32 ASHRAE / ASME / CSA /
      # IEEE identifiers route only this way). What it must NOT come from is
      # a flavor without a claim, whatever the claim-miss looks like: a
      # flavor that accepts anything (`iec.60050` came back as `IANA
      # iec.60050`), or a flavor whose grammar only parses the string by
      # defaulting what the input never spelled (iec answers `CIE` with
      # `IEC CIE`, astm answers `123` with `ASTM 123`). Reporting that no
      # flavor could be determined beats inventing one.
      next unless prefix_owners.include?(mod)

      fallback ||= parsed unless accepts_anything?(mod)
    end

    return fallback if fallback
    raise first_error.to_parse_error if first_error

    raise Pubid::Errors::ParseError,
          "no registered flavor could parse #{string.inspect}"
  end
  private_class_method :parse_by_prefix

  # One failed flavor parse of the dispatch loop, stripped to the fields the
  # eventual raise needs: the message, input and flavor strings plus the
  # engine's failure position as an Integer (issue #803). The error object is
  # NOT retained — Ruby chains the engine's own failure (a
  # +Parsanol::ParseFailed+) as the raised error's cause, and that chain holds
  # the {Parsanol::Source} with the subject string, a scanner, a regex cache
  # and the engine's slice and position pools; the plateau campaign measured
  # millions of such failures alive across long compiles. The engine-side
  # half of the same fix is parsanol-ruby#123 (position as an Integer, cause
  # chain cut); this record is the dispatcher half.
  #
  # The +parse_failure_cause+ of the reconstructed error stays nil, as it
  # already is for every raise site on this path (the PARG backend passes
  # nil; the synthetic flavor failures pass nil), and the error is built
  # outside any rescue, so no engine error is attached as its cause.
  DispatchFailure = Struct.new(:message, :input, :flavor, :position) do
    # The error raised when the dispatch ends with no flavor able to parse
    # the input. Carries only strings and the Integer position.
    # @return [Errors::ParseError]
    def to_parse_error
      Errors::ParseError.new(message, nil, input: input, flavor: flavor,
                                           position: position)
    end

    # The record of one failed candidate parse. +input+ prefers the error's
    # own +input+ — what the flavor actually fed its grammar, which a
    # preprocessing flavor may spell differently from the string the
    # dispatch was asked about — so the raised error reports the same input
    # it always did.
    # @param error [Errors::ParseError]
    # @param string [String]
    # @return [DispatchFailure]
    def self.from(error, string)
      new(error.message, error.input || string, error.flavor,
          engine_position(error))
    end

    # The engine's failure position, walked off the Ruby cause chain the
    # engine error carries ({Parsanol::ParseFailed#parse_failure_cause} holds
    # an Integer position). A synthetic failure without an engine cause has
    # none.
    # @param error [Errors::ParseError]
    # @return [Integer, nil]
    def self.engine_position(error)
      cause = error.cause
      until cause.nil?
        position = cause_position(cause)
        return position if position

        cause = cause.cause
      end
      nil
    end

    # @param cause [Exception, nil] one link of the engine error chain
    # @return [Integer, nil]
    def self.cause_position(cause)
      return unless cause.respond_to?(:parse_failure_cause)

      failure = cause.parse_failure_cause
      position = failure.position if failure.respond_to?(:position)
      position if position.is_a?(Integer)
    end
  end
  private_constant :DispatchFailure

  # Flavor modules that own a prefix +string+ starts with, longest prefix
  # first. Deduplicated by module identity, so an alias registration is not
  # tried twice.
  #
  # These are the flavors with an actual claim on the string; a parse from one
  # of them is trusted even when the flavor normalises on render.
  #
  # @param string [String] a human-readable identifier
  # @return [Array<Module>]
  # @api private
  def self.candidates_by_prefix(string)
    ordered = []
    routing_table.each do |prefix, modules|
      ordered.concat(modules) if prefix_match?(string, prefix)
    end
    # An umbrella flavor goes after the other owners (stable partition).
    ordered.compact.uniq.partition { |mod| !routing_umbrella?(mod) }.flatten
  end
  private_class_method :candidates_by_prefix

  # @param mod [Module] a flavor module
  # @return [Boolean] see {PrefixesSupport#routing_umbrella?}
  # @api private
  def self.routing_umbrella?(mod)
    mod.respond_to?(:routing_umbrella?) && mod.routing_umbrella?
  end
  private_class_method :routing_umbrella?

  # Every other registered flavor, for the exhaustive second pass.
  #
  # @param exclude [Array<Module>] modules already tried
  # @return [Array<Module>]
  # @api private
  def self.other_candidates(exclude)
    ordered = []
    each_prefix_flavor_module { |mod| ordered << mod }
    ordered.compact.uniq - exclude
  end
  private_class_method :other_candidates

  # The dispatch order for +string+ — prefix owners first, then every other
  # flavor — filtered down to the flavors +string+ is not known to be
  # incompatible with ({flavor_compatible?}). A filter: the survivors keep
  # the exact original order (issue #803).
  #
  # The prune applies only when +string+ HAS a declared leading prefix. A
  # string no prefix owns keeps the full walk: the testsuite corpus showed
  # flavors accepting leading tokens their own {PrefixesSupport} table never
  # declared there (BSI committee documents "14/30300822 DC", standalone
  # amendments "AMD 11015", CEN stage prefixes "FprEN 16114:2011", EVS
  # "prEVS-EN 100:2026", CSA "CAN3-A451.1-M86", IALA "S-201") — where no
  # declared prefix occurs, the prefix data bounds nothing and every parser
  # has to run.
  #
  # @param string [String] a human-readable identifier
  # @param prefix_owners [Array<Module>] see {candidates_by_prefix}
  # @return [Array<Module>]
  # @api private
  def self.dispatch_candidates(string, prefix_owners)
    each_dispatch_candidate(string, prefix_owners).to_a
  end
  private_class_method :dispatch_candidates

  # Yield the dispatch candidates for +string+ in order, applying the
  # compatibility prune lazily as each candidate is reached.
  #
  # The prune is a filter over the full order, so yielding on demand produces
  # exactly the sequence {dispatch_candidates} returns. Lazily matters for a
  # cold process: {flavor_compatible?} can reject without parsing (the
  # precomputed {BARE_ACCEPTING_FLAVOR_KEYS} lookup and prefix scan are pure
  # Ruby), and a later candidate need not be yielded at all once an earlier
  # candidate satisfies {parse_by_prefix}.
  #
  # @param string [String] a human-readable identifier
  # @param prefix_owners [Array<Module>] see {candidates_by_prefix}
  # @return [Enumerator<Module>]
  # @api private
  def self.each_dispatch_candidate(string, prefix_owners)
    ordered = prefix_owners + other_candidates(prefix_owners)
    return ordered.each if prefix_owners.empty?

    lowered = string.downcase
    Enumerator.new do |yielder|
      ordered.each do |mod|
        yielder << mod if flavor_compatible?(mod, lowered)
      end
    end
  end
  private_class_method :each_dispatch_candidate

  # A meaningless string no real identifier scheme should claim. Used to find
  # the flavors whose grammar accepts anything.
  ROUTING_PROBE = "zzqx-nonsense-9714"
  private_constant :ROUTING_PROBE

  # Unprefixed probe shapes for the bare-acceptance classification: the bare
  # (publisher-less) forms a grammar can accept, one representative per
  # observed shape family. Measured acceptance over the registered flavors:
  #
  #   * "123" — a bare number (astm, iec, ieee, iso, nist, iana, adobe)
  #   * "1234-56" — a bare dash-number (ogc)
  #   * "abc" — a bare slug (adobe, iana)
  #   * "TR 123" — a bare series token + number (ashrae, gb, iec, iso)
  #   * "978-1-56619-909-4" — a valid bare ISBN-13 (isbn)
  #   * "10.1234/foo" — a bare DOI (doi, doi_pfs)
  #   * "AB/CD" — a bare slash-delimited designation (un, whose grammar
  #     takes any two-token slash shape far outside its own UN prefix)
  #   * "TS 1.1" — a bare series token + dotted version (tgpp, whose TS/TR
  #     series designations need no 3GPP prefix)
  #
  # A flavor that parses ANY of these accepts unprefixed input, so the
  # dispatch prune (issue #803) may never drop it — its grammar does not
  # require a leading prefix, and a string carrying none of its prefixes can
  # still be its identifier. The measured result is precomputed in
  # {BARE_ACCEPTING_FLAVOR_KEYS}; the routing spec re-probes every flavor with
  # these shapes so the table cannot silently drift from the grammars.
  BARE_FORM_PROBES = ["123", "1234-56", "abc", "TR 123", "978-1-56619-909-4",
                      "10.1234/foo", "AB/CD", "TS 1.1"].freeze
  private_constant :BARE_FORM_PROBES

  # The flavors whose grammar accepts an unprefixed input, measured over
  # {BARE_FORM_PROBES}. Precomputed instead of probed at runtime: probing a
  # flavor calls its parser, which compiles its PARG grammar on a cold
  # process — routing one prefixed string used to compile every flavor's
  # grammar just to classify them.
  BARE_ACCEPTING_FLAVOR_KEYS = %i[
    3gpp adobe ashrae astm bsi doi doi_pfs iana iec ieee isbn iso nist ogc un
  ].freeze
  private_constant :BARE_ACCEPTING_FLAVOR_KEYS

  # True when +mod+'s grammar accepts an arbitrary slug.
  #
  # `adobe` and `iana` do, by design — their identifiers genuinely are free
  # text. That makes them unsafe as a fallback: whichever came first in
  # registry order would claim every string no other flavor matched, and
  # answer with structure the input never had.
  #
  # Detected by probing rather than by a hardcoded list, so a flavor that
  # acquires (or loses) an anything-goes grammar is classified correctly
  # without anyone remembering to edit a constant. Computed once per module.
  #
  # @param mod [Module] a flavor module
  # @return [Boolean]
  # @api private
  def self.accepts_anything?(mod)
    store = Pubid::RactorSupport.store(self)
    store[:accepts_anything] ||= {}
    return store[:accepts_anything][mod] if store[:accepts_anything].key?(mod)

    store[:accepts_anything][mod] =
      begin
        mod.parse(ROUTING_PROBE)
        true
      rescue StandardError, Pubid::Errors::ParseError
        false
      end
  end
  private_class_method :accepts_anything?

  # True when +mod+ is a possible reader of +lowered_string+ — the dispatch
  # prune (issue #803) drops a flavor only when this answers false, and the
  # answer is built so a kept flavor is never a wrong keep: the two escape
  # hatches ({accepts_bare?}, any prefix occurrence anywhere) each err
  # toward keeping.
  #
  # @param mod [Module] a flavor module
  # @param lowered_string [String] the input, downcased once by the caller
  # @return [Boolean]
  # @api private
  def self.flavor_compatible?(mod, lowered_string)
    # Prefix occurrence is a pure string scan and usually proves compatibility
    # for a kept flavor. Check it before the {accepts_bare?} table lookup.
    return true if prefix_occurs?(mod, lowered_string)

    accepts_bare?(mod)
  end
  private_class_method :flavor_compatible?

  # True when any declared prefix of +mod+ occurs in +lowered_string+ at a
  # token-start position.
  #
  # @param mod [Module] a flavor module
  # @param lowered_string [String] the input, downcased once by the caller
  # @return [Boolean]
  # @api private
  def self.prefix_occurs?(mod, lowered_string)
    mod.prefixes.any? do |prefix|
      prefix_token_occurs?(lowered_string, prefix.downcase)
    end
  end
  private_class_method :prefix_occurs?

  # True when +lowered_prefix+ occurs in +lowered_string+ at a token-start
  # position: preceded by the start of the string or by a non-alphanumeric
  # character — the leading half of the {prefix_match?} boundary rule,
  # applied at every position instead of only the first.
  #
  # The trailing half is deliberately NOT applied: a flavor's prefix may be
  # glued to what follows it in a form its grammar accepts
  # ("ISO/ASTMTR52905-EB" carries ASTM directly against the TR type token),
  # so requiring a trailing boundary would drop exactly the flavor that
  # parses the string.
  #
  # @param lowered_string [String]
  # @param lowered_prefix [String]
  # @return [Boolean]
  # @api private
  def self.prefix_token_occurs?(lowered_string, lowered_prefix)
    index = -1
    while (index = lowered_string.index(lowered_prefix, index + 1))
      return true if index.zero?

      boundary = lowered_string[index - 1]
      return true unless /[a-z0-9]/.match?(boundary)
    end
    false
  end
  private_class_method :prefix_token_occurs?

  # Typographic dash code points that a flavor's normalizer folds to ASCII
  # hyphen: HYPHEN U+2010, NON-BREAKING HYPHEN U+2011, FIGURE DASH U+2012,
  # EN DASH U+2013, EM DASH U+2014, HORIZONTAL BAR U+2015 and MINUS SIGN
  # U+2212.
  DASH_VARIANTS = /[\u2010-\u2015\u2212]/
  private_constant :DASH_VARIANTS

  # True when +left+ and +right+ differ only by {DASH_VARIANTS} versus ASCII
  # "-".
  #
  # @param left [String]
  # @param right [String]
  # @return [Boolean]
  # @api private
  def self.dash_equivalent?(left, right)
    has_dash_left = left.match?(DASH_VARIANTS)
    has_dash_right = right.match?(DASH_VARIANTS)
    return false unless has_dash_left || has_dash_right

    left.gsub(DASH_VARIANTS, "-") == right.gsub(DASH_VARIANTS, "-")
  end
  private_class_method :dash_equivalent?

  # True when +mod+'s grammar accepts an unprefixed input — a bare form none
  # of its prefixes leads. astm reads "123" as "ASTM 123", iec reads "CIE" as
  # "IEC CIE", isbn reads a bare ISBN, doi reads a bare "10.…": such a flavor
  # owns strings that carry no prefix token of its at all, so the dispatch
  # prune (issue #803) may never drop it from the walk.
  #
  # Read from the precomputed {BARE_ACCEPTING_FLAVOR_KEYS} table, measured
  # over {BARE_FORM_PROBES}. Probing at runtime is deliberately avoided:
  # each probe parse compiled the flavor's PARG grammar on a cold process.
  # The dispatch spec re-probes every registered flavor and fails when the
  # table disagrees with the grammars.
  #
  # @param mod [Module] a flavor module
  # @return [Boolean]
  # @api private
  def self.accepts_bare?(mod)
    BARE_ACCEPTING_FLAVOR_KEYS.include?(mod.prefix_flavor_key)
  end
  private_class_method :accepts_bare?

  # One probe parse of the bare-acceptance calibration: true when +mod+'s
  # grammar accepts +probe+.
  #
  # @param mod [Module] a flavor module
  # @param probe [String] a {BARE_FORM_PROBES} shape
  # @return [Boolean]
  # @api private
  def self.parses_probe?(mod, probe)
    mod.parse(probe)
    true
  rescue StandardError, Pubid::Errors::ParseError
    false
  end
  private_class_method :parses_probe?

  # Prefix => flavor modules, longest prefix first, built once.
  #
  # {prefix_flavors} rebuilds its index on every call, iterating every
  # registered flavor; routing consulted it twice per parse. The registry is
  # static once +eager_load_flavors!+ has run, so the table is memoised here
  # rather than making the public method's cost implicit.
  #
  # The memo is never invalidated, which is safe for every flavor shipped in
  # this gem — they are all +Pubid+-namespace constants that
  # +eager_load_flavors!+ loads before the first parse. A flavor registered
  # from OUTSIDE that namespace after the first {parse} call would miss its
  # prefix priority (it is still tried in the exhaustive second pass, so it is
  # reachable, just not preferred). Bust the memo in +Registry.register+ if
  # out-of-namespace flavors ever become a supported extension point.
  #
  # @return [Hash{String => Array<Module>}]
  # @api private
  def self.routing_table
    store = Pubid::RactorSupport.store(self)
    store[:routing_table] ||= begin
      index = prefix_flavors
      index.keys
           .sort_by { |prefix| -prefix.length }
           .to_h { |prefix| [prefix, index[prefix].map { |key| Registry.get(key) }] }
    end
  end
  private_class_method :routing_table

  # True when +string+ starts with +prefix+ at a token boundary, so "ISO" does
  # not claim "ISOFIX" and "BS" does not claim "BSI". A boundary is the end
  # of the string or any non-alphanumeric character, so a registered prefix
  # can be followed by a space ("ISO 9001") or by a slash attaching a type
  # token ("ISO/TR 25901-1:2016").
  #
  # Public (not +@api private+) so a flavor's own prefix routing - GOST's
  # foreign-adoption lookup, currently the only caller outside this file -
  # can reuse the exact boundary rule {parse_by_prefix} uses, rather than
  # keeping a second copy that can drift out of sync.
  #
  # @param string [String]
  # @param prefix [String]
  # @return [Boolean]
  def self.prefix_match?(string, prefix)
    return false unless string.start_with?(prefix)

    rest = string[prefix.length]
    rest.nil? || !/[A-Za-z0-9]/.match?(rest)
  end

  def self.detect_flavor_from_urn(urn)
    # urn:iso:std:... → "iso"
    # urn:iec:std:... → "iec"
    # urn:mrn:iala:pub:... → "iala": MRN URNs carry an assigning authority
    # where ISO-style URNs carry their namespace, so routing follows the
    # authority (works for any future MRN assignee, not only IALA).
    parts = urn.downcase.split(":")
    return parts[2] if parts[1] == "mrn"

    parts[1] # The namespace part after "urn"
  end

  # Trigger autoloads for every declared flavor module so that
  # Registry is populated before URN dispatch needs it. Safe to call
  # repeatedly; no-op after the first invocation.
  #
  # The constant filter allows a digit inside the name (the +0-9+ in the regex)
  # so digit-bearing flavor modules such as +W3c+ are loaded/registered too —
  # without it +W3c+ is silently dropped from the registry enumeration and thus
  # from every registry-driven cross-flavor spec.
  def self.eager_load_flavors!
    store = Pubid::RactorSupport.store(self)
    return if store[:flavors_loaded]

    constants.each do |c|
      next unless c.to_s.match?(/\A[A-Z][a-zA-Z0-9]+\z/)

      begin
        const_get(c)
      rescue StandardError
        nil
      end
    end
    store[:flavors_loaded] = true
  end

  # Static leading prefix tokens for a single flavor.
  #
  # @param flavor [Symbol, String] a registered flavor name (e.g. +:iso+)
  # @return [Array<String>] the flavor's prefixes (see {PrefixesSupport})
  # @raise [ArgumentError] if the flavor is not registered
  def self.prefixes(flavor)
    mod = Registry.get(flavor)
    raise ArgumentError, "unknown flavor: #{flavor.inspect}" unless mod

    mod.prefixes
  end

  # Reverse index mapping every canonical prefix token to the flavor(s) that
  # own it — the exact routing table relaton needs. Co-published prefixes list
  # every co-publisher (e.g. +"ISO/IEC" => [:iec, :iso]+); see the inclusion /
  # exclusion policy documented on {PrefixesSupport}.
  #
  # The +:cen+ alias of +:cen_cenelec+ is de-duplicated by module identity, so a
  # prefix is attributed to a flavor's canonical
  # {PrefixesSupport#prefix_flavor_key} exactly once.
  #
  # @return [Hash{String => Array<Symbol>}] prefix token => sorted flavor keys,
  #   e.g. +{ "ISO" => [:iso], "ISO/IEC" => [:iec, :iso], ... }+
  def self.prefix_flavors
    index = Hash.new { |h, k| h[k] = [] }
    each_prefix_flavor_module do |mod|
      key = mod.prefix_flavor_key
      mod.prefixes.each { |prefix| index[prefix] |= [key] }
    end
    index.transform_values(&:sort).sort.to_h
  end

  # Yields each unique flavor module that exposes +prefixes+ exactly once,
  # collapsing alias registrations (e.g. +:cen+ and +:cen_cenelec+ both point to
  # +Pubid::CenCenelec+) by module identity.
  # @yieldparam mod [Module] a flavor module
  def self.each_prefix_flavor_module
    eager_load_flavors!
    seen = {}
    Registry.flavor_names.each do |flavor_name|
      mod = Registry.get(flavor_name)
      next if seen.key?(mod) || !mod.respond_to?(:prefixes)

      seen[mod] = true
      yield mod
    end
  end

  # Typed-stage lookup by abbreviation, across flavors.
  #
  # Each flavor module memoises +all_typed_stages+ over its own +Identifiers+
  # namespace, so an abbreviation only one flavor uses is invisible from any
  # other: +Pubid::Iso.locate_stage("ADTS")+ is nil while
  # +Pubid::Iec.locate_stage("ADTS")+ finds it. A consumer that holds an
  # abbreviation but not the owning flavor had nowhere to ask.
  #
  # @param abbr [String, Symbol] the stage abbreviation (case-insensitive)
  # @param flavor [Symbol, String, nil] search this flavor only; nil searches
  #   every registered flavor and returns the first match
  # @return [Object, nil] the flavor's typed-stage object, or nil. The class is
  #   flavor-specific: most return {Pubid::Components::TypedStage}, but IEEE
  #   has its own +Ieee::Components::TypedStage+, which is not a subclass.
  # @raise [ArgumentError] if +flavor+ names a flavor that is not registered
  def self.locate_stage(abbr, flavor: nil)
    return locate_stage_in(Registry.get(flavor), abbr, flavor) if flavor

    each_stage_flavor_module do |mod|
      stage = mod.locate_stage(abbr)
      return stage if stage
    end
    nil
  end

  # Every flavor that knows +abbr+ — the diagnostic companion to
  # {locate_stage}, for telling a consumer which module owns a stage.
  #
  # @param abbr [String, Symbol] the stage abbreviation (case-insensitive)
  # @return [Array<Symbol>] registered flavor keys, sorted
  def self.locate_stage_flavors(abbr)
    found = []
    each_stage_flavor_module do |mod, flavor_name|
      found << flavor_name.to_sym if mod.locate_stage(abbr)
    end
    found.sort
  end

  # Yields each unique flavor module that implements +locate_stage+, exactly
  # once. Three registered flavors (adobe, easc, gost) define no typed stages
  # at all, so a cross-flavor sweep must skip them rather than raise on the
  # first one it reaches; alias registrations are collapsed by module identity,
  # as in {each_prefix_flavor_module}.
  #
  # @yieldparam mod [Module] a flavor module
  # @yieldparam flavor_name [String] the registry key it was reached under
  def self.each_stage_flavor_module
    eager_load_flavors!
    seen = {}
    Registry.flavor_names.each do |flavor_name|
      mod = Registry.get(flavor_name)
      next if seen.key?(mod) || !mod.respond_to?(:locate_stage)

      seen[mod] = true
      yield mod, flavor_name
    end
  end

  # @api private
  def self.locate_stage_in(mod, abbr, flavor)
    raise ArgumentError, "unknown flavor: #{flavor.inspect}" unless mod
    return nil unless mod.respond_to?(:locate_stage)

    mod.locate_stage(abbr)
  end
  private_class_method :locate_stage_in
end
