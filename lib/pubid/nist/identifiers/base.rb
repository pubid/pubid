# frozen_string_literal: true

module Pubid
  module Nist
    # NIST/NBS flavor base class. Canonical name Pubid::Nist::Identifier; every
    # concrete NIST identifier (Identifiers::*) descends from it. Being a real Pubid::Identifier subclass gives
    # native `is_a?` identity and the shared polymorphic `from_hash`.
    class Identifier < ::Pubid::Identifier
      # Delegate to the flavor module so callers can use
      # `Pubid::Nist::Identifier.parse` consistently with other flavors.
      def self.parse(identifier)
        Pubid::Nist.parse(identifier)
      end

      # Compact, index-friendly serialization (mirrors the key_value flavors
      # ISO/ITU/ETSI, without a 38-field key_value block). Two transforms,
      # applied symmetrically by to_hash/from_hash so the round-trip stays
      # idempotent:
      #   - flatten the single-value Code components (series, number) to bare
      #     scalars — `value` is the only stored field. NIST's
      #     `Components::Code#part` is a *computed* reader
      #     (`value.split("-").last`), and prefix/subpart/parts are never
      #     assigned on series/number, so the scalar `value` is lossless:
      #     expand recomputes exactly what the object would compute anyway;
      #   - flatten the plain single-value components (volume) to bare scalars
      #     too — `Components::Volume` holds only `value`, so it expands to a
      #     bare { "value" => … } with no part;
      #   - drop the redundant build artifacts, decomposed pieces of the
      #     canonical number that identity/rendering never read.
      COMPACT_FLAT_CODES = %w[series subseries].freeze
      COMPACT_FLAT_VALUES = %w[volume].freeze
      COMPACT_DROP_ATTRS = %w[first_number second_number].freeze

      # A compound sub-series keeps its space in the series value and turns
      # it into a dot in the MR face, the DOI suffix NIST publishes.
      MR_SERIES_FACES = { "NWIRP GCR" => "NWIRP.GCR" }.freeze

      # Deserialize a (possibly compact) hash: expand the flattened scalars
      # back into Code sub-hashes, then let the shared polymorphic from_hash
      # do the real work. Nested `base` documents are expanded recursively by
      # their own from_hash via apply_mappings, so only this level is touched.
      def self.from_hash(data, options = {})
        id = super(normalize_deserialized_shapes(expand_compact_hash(data)),
                   options)
        derive_subseries(id)
        # A bare-FIPS row written before the series default existed holds
        # `publisher_was_parsed: false` and no publisher; parse now fills
        # it, so from_hash must too, or the row is no longer == the parse.
        id.apply_series_default_publisher if id.is_a?(Identifier)
        id
      end

      # The parse path builds a shape the stored rows lost on the way
      # through the wire, and Law 1b (parse(render(x)).to_hash == x.to_hash)
      # needs it restored on deserialization: a `part` hash without a `type`
      # is the letter suffix — the parse of the printed face ("NIST NCSTAR
      # 1A") carries `type: ""`, and Part#to_s renders just the letter for
      # it; left nil the component fell back to the annex face ("1nA")
      # instead, a different document. Every type-less value in the published
      # index is a single letter, so the inference is safe.
      def self.normalize_deserialized_shapes(data)
        return data unless data.is_a?(::Hash)

        part = data["part"]
        return data unless part.is_a?(::Hash) && !part.key?("type") && !part.key?(:type)

        out = data.dup
        out[out.key?("part") ? "part" : :part] = { **part, "type" => "" }
        out
      end

      # An SP row's `subseries` is derived metadata ("800" from "800-53",
      # Appendix A.2), computed by the Builder on parse but absent from rows
      # written before that derivation existed — parse always recomputes it,
      # so from_hash must too, by the Builder's own condition.
      def self.derive_subseries(id)
        return unless id.is_a?(Identifiers::SpecialPublication) && id.subseries.nil?

        code = derive_subseries_code(id.number.to_s)
        id.subseries = Components::Code.new(value: code) if code
      end

      # The SP subseries code of a report-num-like first number ("800-53" →
      # "800", "1190GB-12" → "1190GB"), or nil. The same two rules the
      # Builder applies on parse (Identifiers::SpecialPublication).
      def self.derive_subseries_code(number)
        first = number.to_s.split("-").first.to_s
        if Identifiers::SpecialPublication::SP_SUBSERIES.include?(first)
          first
        elsif (m = first.match(/\A(\d+GB)\b/)) &&
            Identifiers::SpecialPublication::SP_SUBSERIES.include?(m[1])
          m[1]
        end
      end

      # Expand a compact hash in place-safe fashion: a scalar series/number
      # becomes { "value" => …, "part" => <last-dash segment> }.
      def self.expand_compact_hash(data)
        return data unless data.is_a?(::Hash)

        out = data.dup
        COMPACT_FLAT_CODES.each do |key|
          out[key] = expand_code(out[key]) if out[key].is_a?(::String)
        end
        COMPACT_FLAT_VALUES.each do |key|
          out[key] = { "value" => out[key] } if out[key].is_a?(::String)
        end
        # Legacy index rows (the pre-flattening component era) carry the
        # number as a {"value" => …} Hash; the attribute is a plain
        # string now, so the Hash collapses to its scalar before the
        # assignment dumps it (pubid#540).
        if out["number"].is_a?(::Hash) && out["number"].key?("value")
          out["number"] = out["number"]["value"]
        end
        out
      end

      # A flattened Code scalar -> { "value" => …, "part" => <last-dash seg> }.
      def self.expand_code(value)
        code = { "value" => value }
        code["part"] = value.split("-").last if value.include?("-")
        code
      end

      # Serialize, then apply the compact transforms (recursing into a nested
      # `base`, which lutaml serialized via its own transform — bypassing this
      # override — so it is not compacted otherwise).
      def to_hash(*args)
        hash = super
        compact_hash!(hash) if hash.is_a?(::Hash)
        hash
      end

      def compact_hash!(hash)
        COMPACT_DROP_ATTRS.each { |key| hash.delete(key) }
        (COMPACT_FLAT_CODES + COMPACT_FLAT_VALUES).each do |key|
          value = hash[key]
          next unless value.is_a?(::Hash) && value.key?("value")

          hash[key] = value["value"]
        end
        compact_hash!(hash["base"]) if hash["base"].is_a?(::Hash)
        hash
      end
      private :compact_hash!

      # Default: no typed stages. Subclasses override as needed.
      def self.typed_stages
        []
      end

      # Generate URN for this identifier
      #
      # @return [String] URN representation

      # Plain string ("NIST"/"NBS"), not a Components::Publisher wrapper: the
      # value is a single token, so a string serializes flat
      # (`publisher: NBS`, not `publisher: {publisher: NBS}`) and accepts the
      # raw string the circular/supplement builders pass straight through.
      attribute :publisher, :string
      attribute :series, Components::Code # Set by Builder from parsed data
      # SP subseries (Appendix A.2 of the NIST PubID Syntax): for "NIST SP 800-53"
      # the subseries is "800" and the sequence is "53". Populated by the Builder
      # when the series is "SP" and the first number matches a known subseries
      # code. Informational metadata derived from series+number — ignored in
      # equality so a manually-built id (without subseries set) still equals a
      # parsed one.
      attribute :subseries, Components::Code
      # Plain :string. NIST never populated the Code beyond `value`: `subpart`
      # is set nowhere, and `part` was a reader splitting `value` on "-" that
      # no library code called. `series`, `subseries`, `first_number`,
      # `second_number` and `parts` keep the component.
      attribute :number, :string
      # NIST never uses `subpart`; declare it so the inherited Components::Code
      # does not disagree with this class (the determinism landmine).
      attribute :subpart, :string

      # V2 COMPONENTS (Lutaml::Model objects) - PROPER SEPARATION
      # `edition` (Components::Edition: type + id + additional_text) is the
      # single source of truth for edition/revision. The former
      # `edition_component` (a byte-identical duplicate) and the `revision`
      # string (always "#{edition.type}#{edition.id}") were unfinished V1->V2
      # migration aliases; both removed. `#revision` survives as a derived
      # reader below.
      attribute :edition, Components::Edition # Edition (type + id): e2, e2021, r5, -3
      attribute :volume, Components::Volume # Volume component (v6)
      attribute :part, Components::Part  # Part component (n1 or pt1)
      attribute :stage, Components::Stage
      attribute :version_component, Components::Version
      attribute :update_component, Components::Update
      attribute :translation_component, Components::Translation
      attribute :issue_number, Components::IssueNumber
      attribute :parsed_format, :string  # :mr, :short, :long, :abbrev
      # Whether the publisher prefix (NIST/NBS) should be rendered. Defaults
      # to true so the common publisher-bearing id need not serialize the
      # flag at all — the Builder only assigns it (false) for prefix-less
      # inputs, so `to_hash` carries `publisher_was_parsed: false` only in
      # that case and omits it otherwise. (lutaml emits a boolean iff it was
      # explicitly assigned; an omitted key loads as this default.)
      attribute :publisher_was_parsed, :boolean, default: -> { true }

      # LEGACY attributes (keep for backward compatibility during migration)
      attribute :parts, Components::Code, collection: true
      attribute :revision_year, :string # Year for revision (e.g., r6/1925, r1963, rJun1992)
      attribute :revision_month, :string # Month for revision (e.g., rJun1992)
      attribute :edition_year, :string # Legacy edition year for backward compatibility
      attribute :version, :string
      attribute :update, Components::Update
      attribute :year, :integer
      attribute :month, :integer

      # Additional attributes for complex patterns
      attribute :first_number, Components::Code
      attribute :second_number, Components::Code
      attribute :update_number, :string
      attribute :update_year, :string
      attribute :addendum, :string
      attribute :addendum_number, :string
      # Single source of truth for the supplement: a structured component with
      # isolated parts (number / year / month / date-range / revision), so a
      # supplement's year is queryable independently of its number. Presence
      # (non-nil) means "is a supplement"; an all-empty component is a bare
      # "sup" marker. Replaces the former flat :supplement string plus the
      # separate date-range/has_revision fields.
      attribute :supplement, Components::Supplement
      attribute :errata, :string
      attribute :index, :string
      attribute :insert, :string
      attribute :section, :string
      attribute :appendix, :string
      attribute :translation, :string
      attribute :draft, :string
      attribute :draft_number, :string # For -draft N → N pd rendering

      # Default series_code — subclasses override to provide a normalized series name.
      def series_code
        nil
      end

      def initialize(**attributes)
        # This override calls `super()` with no attributes and assigns through
        # setters instead, so it bypasses the base constructor's coercion and
        # unknown-key check. Apply them here to keep the cross-flavor contract.
        attributes = self.class.normalize_init_attributes(attributes)
        super()

        attrs = self.class.attributes
        attributes.each do |key, value|
          next if value.nil?

          setter = :"#{key}="
          public_send(setter, value) if attrs.key?(key)
        end

        # NOTE: Compound number building is handled by the Builder class
        # Do NOT build compound numbers here - let the builder apply special patterns first
        # See lib/pubid/nist/builder.rb lines 368-472 for compound number logic
      end

      # Attributes that are not part of an identifier's logical identity, so
      # `==`, `hash` and `===` skip them (Pubid::EqualityIgnored). They
      # diverge between equally-valid spellings of the same id (e.g. long
      # "Rev. 1" vs short "r1"):
      #   - first_number/second_number: decomposed parts of the canonical
      #     :number, retained from the parse for building
      #   - subseries: derived from series+number (which SP subseries the
      #     document belongs to); populated by the Builder for known SP
      #     subseries codes. Ignored so a manually-built id without
      #     subseries set still equals a parsed one. Derived, not spelled,
      #     so it stays an atom of the pubid-scheme URN.
      #   - parsed_format: records the input format for round-trip rendering
      # `#weight` and the older `#matches?` read this list too.
      EQUALITY_IGNORED_ATTRS = %i[
        first_number second_number parsed_format subseries
      ].freeze

      # The list above, plus the other input spellings that are facets of
      # the pubid-scheme URN (issue #656): publisher_was_parsed and
      # translation. (Edition ignores its rendering-only original_prefix
      # the same way.)
      equality_ignored(*EQUALITY_IGNORED_ATTRS, :publisher_was_parsed,
                       :translation)

      # `edition` is the primary edition/revision carrier and is already in
      # the default %i[date year edition version] list. `update`/
      # `update_component` (Components::Update: number+year+month) is a
      # SEPARATE, currently-live discriminator the default list misses — the
      # Letter Circular / Circular "rJun1992"-style revision parses into it,
      # not into `edition` (see Builder#build_dated_identifier), so e.g.
      # "NBS LC 800 rJun1992" and "NBS LC 800 rJul1995" failed to collapse
      # under #to_all_parts/#=== before this override. (`edition_year` and
      # `revision_year`/`revision_month` are NOT added here: the builder
      # always sets `edition_year` alongside the real `edition` component
      # (never alone), and `revision_year`/`revision_month` are transient —
      # converted into `update`/`update_component` and cleared to nil before
      # the object is returned — so neither carries live information outside
      # what `edition`/`update` already do.)
      def self.all_parts_edition_keys
        super + %i[update update_component]
      end

      # The publisher a series implies when the input spells none. The
      # Builder fills it after it records `publisher_was_parsed: false`, so
      # the bare face still renders without the prefix. nil: no default.
      def self.series_default_publisher
        nil
      end

      # The series an input implies when it spells none — the grammar's
      # default-series plain-number branch (pubid#711: "800-90B" /
      # "NIST 800-90B" carry no series token). The Router dispatches the
      # class from this default and the Builder fills the attribute, so a
      # docnumber-shaped citation parses onto the same identity as the
      # spelled form. nil: no default.
      def self.default_series
        nil
      end

      # Fill the series default publisher on an id whose input spelled
      # none. Shared by the Builder and from_hash, so both construction
      # paths agree.
      def apply_series_default_publisher
        return if publisher || publisher_was_parsed

        self.publisher = self.class.series_default_publisher
      end

      # `===` (subset match) follows #matches?: a publisher the reference
      # did not spell is a wildcard, so bare "FIPS 46" finds "NBS FIPS 46".
      def subset_skipped_attributes
        skipped = super
        publisher_was_parsed ? skipped : skipped | [:publisher]
      end

      # Wildcard / partial-identifier match. Treats +self+ as a QUERY pattern
      # and +candidate+ as a concrete document: every ID part SET on the query
      # must equal the candidate's, while parts left unset (nil/empty) are
      # wildcards that match any value. So a query carrying no edition and no
      # supplement matches that document across ALL editions, years, and
      # supplements — the basis for "select docs by ID parts".
      #
      # Asymmetric (unlike ==): "NBS CIRC 25".matches?("NBS CIRC 25sup1924")
      # is true, but not the reverse. The candidate must be the same class or
      # a subclass so series-level identity still holds.
      #
      # `publisher_was_parsed` records only how the query was spelled, so it
      # is never a criterion; and a publisher the query did not spell (the
      # series default a bare "FIPS 46" fills in) is a wildcard, so the bare
      # query still finds the NBS-era "NBS FIPS 46".
      def matches?(candidate)
        return false unless candidate.is_a?(self.class)

        self.class.attributes.each_key.all? do |name|
          next true unless match_criterion?(name)

          query_val = public_send(name)
          next true if query_val.nil?
          next true if query_val.is_a?(String) && query_val.empty?
          next true if query_val.is_a?(Array) && query_val.empty?

          query_val == candidate.public_send(name)
        end
      end

      # Whether #matches? compares attribute +name+ at all.
      def match_criterion?(name)
        return false if EQUALITY_IGNORED_ATTRS.include?(name)
        return false if name == :publisher_was_parsed

        name != :publisher || publisher_was_parsed
      end
      private :match_criterion?

      # NIST inherits Pubid::Identifier#exclude directly: it now rebuilds via
      # `self.class.new(**attrs)`, so NIST's keyword-only initialize
      # (initialize(**attributes)) works without a local override, and the base
      # version additionally carries the nested-identifier recursion this class's
      # old copy lacked.

      # Short-form supplement fragment ("sup", "sup1924", "supJan1924",
      # "suprev", " supJun1925-Jun1926"), rendered from the structured
      # component. A present-but-empty component is the bare "sup" marker; a
      # number-less date range gets the leading space the number would have
      # supplied. Shared by base and the per-series to_short_style overrides.
      def supplement_short
        return "" unless supplement

        prefix = supplement.range? && !number ? " " : ""
        rendered = supplement.to_s(:short)
        prefix + (rendered.empty? ? "sup" : rendered)
      end

      # Derived, read-only revision string ("r5", "e1979", "-3") for backward
      # compatibility. `edition` is the single stored representation; this is
      # never persisted, compared, or merged — just a convenience view of it.
      # @return [String, nil] revision string (e.g., "r5") or nil
      def revision
        "#{edition.type}#{edition.id}" if edition&.type && edition.id
      end

      # Backward compatibility: translation method returns translation_component
      # This allows tests to use parsed.translation.language instead of parsed.translation_component.language
      def translation
        translation_component
      end

      # Backward compatibility: language method returns translation_component
      # This allows tests to use parsed.language instead of parsed.translation_component
      def language
        translation_component
      end

      # Override parent render to pass NIST-specific format option through
      # to the renderer. Pubid::Identifier#render only forwards
      # :with_edition; NIST needs :nist_format for multi-format support.
      def render(format: :human, **opts)
        registry = self.class.format_registry
        unless registry
          raise ArgumentError, "No format registry configured on #{self.class}"
        end

        renderer = registry.renderer_for(format)
        unless renderer
          raise ArgumentError, "No renderer registered for format: #{format}"
        end

        renderer.new(self).render(**opts)
      end

      # Generate identifier string in specified format
      # @param format [:full, :long, :abbreviated, :short, :mr] output format
      def to_s(format = nil)
        # Handle both keyword argument (hash) and positional argument (symbol/string)
        flags = plain_render_flags(format)
        format = format[:format] if format.is_a?(Hash)

        # Default to parsed_format if available (preserves input format on round-trip)
        # Falls back to :short format for output (normalization)
        # Explicit format parameter always overrides parsed_format
        rendered = render(format: :human,
                          nist_format: format || parsed_format&.to_sym || :short)

        # NIST's `to_s` takes a POSITIONAL format and its `render` override
        # builds no rendering context, so neither the flag nor the context
        # reaches the shared hook. Apply the annotation fallback here.
        annotate_plain_render(rendered, **flags)
      end

      # The keyword flags a positional-format `to_s` hands to
      # `annotate_plain_render`. Ruby fills the positional `format` with a
      # Hash when a caller passes keywords, so they arrive here.
      #
      # `with_publisher: false` cuts the leading `NIST`/`NBS` from the
      # finished string ({#publisher_prefixes}), which covers every place a
      # NIST style prints a publisher — the compound `NBS …` series, the
      # `default_publisher` subclasses and a supplement's base — in one
      # step.
      def plain_render_flags(format)
        return {} unless format.is_a?(Hash)

        format.slice(:annotated, :with_publisher)
      end
      private :plain_render_flags

      # The MR style (`NIST.SP.800-53`) is a fixed machine form and ignores
      # `with_publisher:`. The test reads the OUTPUT, not the requested
      # format: several subclasses pick their style themselves (an id parsed
      # from an MR string still renders the short style), so the format a
      # caller asked for does not say which style came back.
      def apply_with_publisher(result, format, with_publisher)
        mr_style = result.is_a?(String) && result.match?(/\A(?:NIST|NBS)\./)
        return result if mr_style

        super
      end
      private :apply_with_publisher

      # Every leading publisher token a NIST short style can print: the
      # parsed publisher, and the two `default_publisher` values.
      def publisher_prefixes
        [publisher.to_s, "NIST", "NBS"]
      end

      # NIST has its own defined MR format (to_mr_style) used by relaton-nist
      # and downstream tooling. The generic Renderers::MrString does not know
      # about NIST series, revisions, supplements, etc., so delegate to the
      # established style for losslessness (issue #142).
      def to_mr_string
        to_mr_style
      end

      # NIST's MR shape is fixed by the pubid standard and stays uppercase
      # (e.g. `NIST.SP.800-53`). The slug, however, must be lowercase to
      # match the cross-flavor convention; project the MR through `downcase`.
      def to_slug
        to_mr_string.downcase
      end

      # Returns weight based on amount of defined attributes
      # Used for ranking identifiers by specificity for conflict resolution
      # @return [Integer] weight score (higher = more specific)
      def weight
        self.class.attributes.keys.inject(0) do |sum, key|
          next sum if EQUALITY_IGNORED_ATTRS.include?(key)

          val = public_send(key)
          val && !val.to_s.empty? ? sum + 1 : sum
        end
      end

      # Merge another document into this one
      # Used for combining document data, preferring more specific values
      # @param document [Base] another NIST document to merge
      # @return [Base] self with merged attributes
      def merge(document)
        return self unless document.is_a?(Pubid::Nist::Identifier)

        attrs = self.class.attributes
        attrs.each_key do |var_name|
          next if var_name == :rendering_style
          next if var_name == :parsed_format

          current_val = public_send(var_name)
          new_val = document.public_send(var_name)
          next unless new_val

          should_merge = case var_name
                         when :publisher, :series, :number
                           true
                         when :edition
                           current_val.nil? || edition_greater?(new_val,
                                                                current_val)
                         when :volume, :part, :version
                           current_val.nil? || (new_val.to_s.length > current_val.to_s.length)
                         when :supplement, :errata, :index, :insert, :section, :appendix, :translation
                           true
                         when :year, :month, :update, :draft
                           true
                         else
                           false
                         end

          public_send(:"#{var_name}=", new_val) if should_merge
        end

        self
      end

      # Helper to compare edition values numerically
      # @return [Boolean] true if edition1 is greater than edition2
      def edition_greater?(edition1, edition2)
        num1 = extract_edition_number(edition1)
        num2 = extract_edition_number(edition2)
        num1 && num2 && num1 > num2
      end

      # Extract numeric value from edition (r3 -> 3, r5 -> 5, e2 -> 2)
      # @return [Integer, nil] the edition number or nil if not extractable
      def extract_edition_number(edition)
        # Handle both String and Edition component
        edition_str = edition.to_s
        # Match patterns like r3, r5, e2, etc.
        match = edition_str.match(/^[er]?(\d+)$/)
        match ? match[1].to_i : nil
      end

      def to_full_style
        # "National Institute of Standards and Technology Special
        # Publication 1000 Part 1 Supplement 3 Section 2 Index Update 5
        # (2021)(en)" - the edition renders its own long form ("Revision
        # 5" / "(2021)"), never the derived revision view alongside it
        result = publisher_full_name
        result += " #{series_full_name}" if series
        result += " #{number}" if number
        result += parts.map { |p| "-#{p}" }.join if parts&.any?

        # The 1.x corpus order: stage, volume, part, revision, version,
        # supplement, section, update; an edition date trails as the
        # parenthesised date before the translation
        result += " #{stage.to_s(:long)}" if stage

        # Volume and issue number in long form: "Volume 6, No. 12" - the
        # component's own v-notation must not leak into the worded form
        if volume && issue_number
          result += " Volume #{volume.value}, #{issue_number.to_s(:long)}"
        elsif volume
          result += " Volume #{volume.value}"
        end

        result += " Part #{part.value}" if part
        result += " #{edition.to_s(:long)}" if edition && !edition_year?
        # A revision riding on a date edition composes at the revision
        # slot ("... Part 2, Revision 3 ... (2001)")
        if edition&.additional_text.to_s =~ /\Ar(\d+)\z/
          result += " Revision #{Regexp.last_match[1]}"
        end
        result += " #{version_component.to_s(:long)}" if version_component
        result += " #{supplement.to_s(:long)}" if supplement
        result += " Section #{section}" if section
        result += " Index" if index
        result += " #{update_component.to_s(:long)}" if update_component

        result += " #{edition.to_s(:long)}" if edition && edition_year?

        # V2: Use translation_component (already includes space)
        result += translation_component.to_s(:long) if translation_component

        result
      end

      def to_abbreviated_style
        # "Natl. Inst. Stand. Technol. Spec. Publ. 800-57 Part 1, Revision 4"
        result = publisher_abbreviated_name
        result += " #{series_abbreviated_name}" if series
        result += " #{number}" if number
        result += " Part #{parts.first}" if parts&.any?

        # The edition renders its own form ("Revision 5" / "(2021)");
        # the derived revision view never renders alongside it
        result += " #{edition.to_s(:long)}" if edition

        # V2: Use version_component
        result += " #{version_component.to_s(:abbrev)}" if version_component

        # V2: Use update_component
        result += " #{update_component.to_s(:abbrev)}" if update_component

        # V2: Use stage
        result += " #{stage.to_s(:abbrev)}" if stage

        # V2: Use translation_component
        result += ", #{translation_component.to_s(:abbrev)}" if translation_component

        result
      end

      def to_short_style
        # "SP 800-187" or "NIST SP 800-187" - handle compound series properly
        result = ""

        # Determine effective publisher
        # Only show publisher if it was explicitly parsed (either directly or from series prefix)
        effective_publisher = if publisher && publisher_was_parsed
                                # Publisher was in input (either as separate field or extracted from "NBS CS" series)
                                publisher.to_s
                              else
                                # No publisher in input, don't show default
                                nil
                              end

        # Determine effective series - PREFER series_code if subclass defines it
        # This allows normalization (e.g., LCIRC → LC in LetterCircular)
        effective_series = if series_code
                             series_code
                           elsif series
                             series.to_s
                           end

        # Special handling for compound series that include publisher prefix
        # If series starts with "NBS " (like "NBS CIRC"), use it as-is
        if effective_series&.start_with?("NBS ")
          result += effective_series
        elsif effective_publisher && effective_series
          result += "#{effective_publisher} #{effective_series}"
        elsif effective_series && publisher_was_parsed
          # Only add "NIST" prefix if publisher was explicitly in the input
          result += "NIST #{effective_series}"
        elsif effective_series
          # No publisher in input, just show series without prefix
          result += effective_series
        end

        result += " #{number}" if number
        result += parts.map { |p| "-#{p}" }.join if parts&.any?

        # "NIST Research Library (YYYY)" — oddball identifier with no number;
        # the year appears in parens rather than as a date component.
        result += " (#{year})" if year && !number

        # Append every optional component the parser may have attached
        # (volume, part, edition, version, supplement, update, stage, ...).
        # Shared with the lossy subclasses so they cannot silently drop a
        # distinguishing component and collide with another document.
        result += append_short_components

        result
      end

      # Render the optional component "tail" that follows
      # publisher/series/number in short (human) form. Extracted from
      # #to_short_style so subclasses that build a series-specific prefix can
      # reuse it instead of hand-listing components (and forgetting some).
      #
      # skip_part: true lets a series that renders its part differently
      # (e.g. FIPS uses dash "-1", not "pt1") emit the part itself and skip
      # the generic part rendering here, while still getting volume/edition/
      # supplement/etc.
      def append_short_components(skip_part: false)
        result = ""
        effective_part = skip_part ? nil : part

        # Volume and Part components (v6n1 notation for CSM, pt1 for SP)
        if volume.is_a?(Components::Volume) && effective_part.is_a?(Components::Part)
          # the volume keeps its leading space before the part
          # ("535 v1pt1"), the corpus form (testsuite 10491/10492)
          result += " #{volume}#{effective_part}"
        elsif effective_part.is_a?(Components::Part)
          # SP and other series: use Part.type to determine format
          result += effective_part.to_s
        # Legacy: Render standalone volume (not part of v#n#)
        elsif volume && !issue_number && !effective_part
          vol_str = volume.is_a?(Components::Volume) ? volume.to_s : "v#{volume}"
          result += vol_str
        elsif volume && issue_number
          # Render volume and issue number in short form: "v6n12"
          vol_str = volume.is_a?(Components::Volume) ? volume.to_s : "v#{volume}"
          result += "#{vol_str}n#{issue_number.number}"
        elsif issue_number
          # A standalone issue renders its own short form (pubid#497 -
          # the metanorma-nist port passes the index here; n4 must not
          # silently drop).
          result += issue_number.to_s(:short)
        end

        # Use edition component properly (e2, e2021, r5, -3)
        # NO space before edition when number present (per NIST spec)
        # Only add space for bare edition (no number case) or if original_prefix has specific format
        # A dash edition with an update renders after the update instead
        # (see deferred_dash_edition? below).
        if edition && !deferred_dash_edition?
          if edition.original_prefix && !edition.original_prefix.empty?
            # original_prefix includes the full prefix (e.g., " Rev. " for verbose format)
            result += edition.to_s
          elsif number
            # Number present, NO space: "800-53r5"
            result += edition.to_s
          else
            # Bare edition, add space: " r5"
            result += " #{edition}"
          end
        end

        # Use version_component if available, else use version string.
        # Attach directly (no leading space) to match edition rendering
        # (e.g. "800-53r5"), so version reads "800-45ver2" not
        # "800-45 ver2".
        if version_component
          result += version_component.to_s(:short)
        elsif version
          result += "ver#{version}"
        end

        # Add supplement. NIST/NBS canonical short form is single-p "sup"
        # with the suffix attached directly, no dash (relaton-data-nist
        # uses "sup2", "sup1940", "supA"); date-range keeps its inner dash.
        # Rendered from the structured component; a present-but-empty
        # component is the bare "sup" marker.
        result += supplement_short

        # Add other attributes
        result += errata.to_s if errata
        result += "insert" if insert
        # The 1.x order is section before index ("sup3sec2indx"); the index
        # spelling is the abbreviated indx (pubid#497) — the full "index"
        # input spelling canonicalizes onto it.
        result += "sec#{section}" if section
        result += "indx" if index
        result += "app" if appendix

        # Add addendum - render as " Add." suffix
        if addendum || addendum_number
          result += " Add."
        end

        # Use update_component if available, else use update string
        if update_component
          result += update_component.to_s(:short)
        elsif update
          result += "-upd#{update}"
        end

        # A historical dash edition ("-N") deferred from the edition slot:
        # the grammar reads the "-N" after the update, not after the
        # number, so it re-parses to the same edition (pubid#954).
        result += edition.to_s if deferred_dash_edition?

        # Add draft - render as {N}pd if draft_number present
        if draft_number
          result += " #{draft_number}pd"
        elsif draft&.to_s&.include?("draft") && !draft.to_s.include?("Draft)")
          result += "-draft"
        end

        # Add stage component (at end, before translation)
        if stage
          result += " #{stage.to_s(:short)}"
        end

        # Use translation_component if available, else use translation string
        # Note: translation_component.to_s already includes the space prefix
        if translation_component
          result += translation_component.to_s(:short)
        elsif translation
          result += " #{translation}"
        end

        result
      end

      # A historical dash edition ("-1") glued to the number reads back as
      # part of the report number ("NBS TN 7C-1" → number "7C-1"), not as
      # an edition — so with an update also present the render/parse
      # closure breaks. The grammar reads the "-N" after the update
      # ("NBS TN 7C/Upd89-1"), so render it there instead (pubid#954).
      def deferred_dash_edition?
        edition && edition.type == "-" &&
          edition.additional_text.to_s.empty? &&
          (update_component || update)
      end

      def to_mr_style
        # "NIST.SP.800-116r1.ipd" (machine-readable with dots)
        result = (publisher || "NIST").to_s

        # Determine effective series - PREFER series_code if subclass defines it
        # This allows normalization (e.g., LCIRC → LC in LetterCircular)
        effective_series = if series_code
                             series_code
                           elsif series
                             series.to_s
                           end

        if effective_series
          result += ".#{MR_SERIES_FACES.fetch(effective_series,
                                              effective_series)}"
        end
        result += ".#{number}" if number
        result += parts.map { |p| "-#{p}" }.join if parts&.any?

        result += append_mr_components

        result
      end

      # Render the optional component tail for machine-readable (MR) form.
      # Mirrors #append_short_components so the MR output is just as lossless;
      # subclasses that override #to_mr_style reuse this instead of
      # hand-listing components. skip_part: behaves as in the short helper.
      def append_mr_components(skip_part: false)
        result = ""
        effective_part = skip_part ? nil : part

        # Volume / Part components (pt1, v6n1, etc.)
        if volume.is_a?(Components::Volume) && effective_part.is_a?(Components::Part)
          result += "#{volume}#{effective_part}"
        elsif effective_part.is_a?(Components::Part)
          result += effective_part.to_s
        elsif volume && !issue_number && !effective_part
          result += (volume.is_a?(Components::Volume) ? volume.to_s : "v#{volume}")
        elsif volume && issue_number
          vol_str = volume.is_a?(Components::Volume) ? volume.to_s : "v#{volume}"
          result += "#{vol_str}n#{issue_number.number}"
        elsif issue_number
          # A standalone issue renders its own short form (pubid#497)
          result += issue_number.to_s(:mr)
        end

        # With a number, the edition glues to it per the NIST spec
        # ("800-53r5"); series-only editions take a dot separator
        # ("NBS.CIRC.e2" — the attested raw spelling; testsuite#5 C4/C5).
        result += if edition
                    number ? edition.to_s : ".#{edition}"
                  else
                    ""
                  end

        # Use version_component
        result += version_component.to_s(:mr) if version_component

        # Supplement (e.g. ".9981sup7") - keep distinct documents distinct;
        # a series-only supplement ("NBS.CIRC.sup") takes the dot itself.
        result += if supplement
                    number ? supplement_short : ".#{supplement_short}"
                  else
                    ""
                  end

        # Use update_component
        result += update_component.to_s(:mr) if update_component

        # Use stage
        result += ".#{stage.to_s(:mr)}" if stage

        # Add addendum - render as ".Add." suffix in MR format
        if addendum || addendum_number
          result += ".Add."
        end

        # Section and index travel with the identifier in MR form too
        # (pubid#497 - sec<N> / indx must not drop)
        result += ".sec#{section}" if section
        result += ".indx" if index

        # Use translation_component
        result += translation_component.to_s(:mr) if translation_component

        result
      end

      # An e-type edition whose id is a date (year or full date)
      # composes as the trailing parenthesised date
      def edition_year?
        edition&.type == "e" && edition.id.to_s =~ /\A\d{4}(\d{2}(\d{2})?)?\z/
      end

      def series_full_name
        {
          "SP" => "Special Publication",
          "FIPS" => "Federal Information Processing Standards Publication",
          "IR" => "Interagency Report",
          "TN" => "Technical Note",
          "CSWP" => "Cybersecurity White Papers",
        }[series.to_s] || series.to_s
      end

      def series_abbreviated_name
        {
          "SP" => "Spec. Publ.",
          "FIPS" => "Fed. Inf. Proc. Stand.",
          "IR" => "Interag. Rep.",
          "TN" => "Tech. Note",
        }[series&.to_s || series_code] || (series&.to_s || series_code)
      end

      def publisher_full_name
        case publisher.to_s
        when "NBS"
          "National Bureau of Standards"
        when "NIST"
          "National Institute of Standards and Technology"
        else
          publisher.to_s
        end
      end

      def publisher_abbreviated_name
        case publisher.to_s
        when "NBS"
          "Natl. Bur. Stand."
        when "NIST"
          "Natl. Inst. Stand. Technol."
        else
          publisher.to_s
        end
      end

      # Default publisher for series without explicit publisher
      # Subclasses can override
      def default_publisher
        "NIST"
      end
    end
  end
end
