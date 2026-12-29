# frozen_string_literal: true

module Pubid
  module Bipm
    # Base class for every BIPM identifier AND the flavor's parse/create entry
    # point — mirrors Pubid::Jis::Identifier. Concrete identifiers under
    # Pubid::Bipm::Identifiers descend from this class.
    #
    # BIPM has several unrelated document families (committee documents,
    # meetings, the Metrologia journal, the SI Brochure and its appendices,
    # mises en pratique, and Consultative-Committee guides) with no shared
    # numbering, so every family-specific attribute lives here as a flat,
    # nil-defaulted attribute and is used only by the classes that need it. The
    # canonical `to_hash` drops any attribute at its default/empty value, so an
    # unused attribute never appears in a family's serialized hash.
    class Identifier < ::Pubid::Identifier
      # Committee acronyms BIPM owns (JCGM excluded — see Pubid::Jcgm).
      GROUPS = %w[
        CIPM CGPM JCRB CCTF CCQM CCT CCL CCAUV CCU CCM CCEM CCPR CCRI
      ].freeze

      # Historic committee names consumer references still use. BIPM renamed the
      # CCDS (Comité Consultatif pour la Définition de la Seconde) to CCTF in
      # 1997 and the index keys the current name, so an alias is resolved at
      # parse time and never stored. Extend the map, not the parser, to add one.
      GROUP_ALIASES = { "CCDS" => "CCTF" }.freeze

      # Every group token the grammar accepts, current names and aliases alike.
      PARSEABLE_GROUPS = (GROUPS + GROUP_ALIASES.keys).freeze

      # Two-letter codes consumer references use for the one-letter language
      # codes BIPM prints. Resolved at parse time, so only "E"/"F" is stored.
      LANGUAGE_ALIASES = { "EN" => "E", "FR" => "F" }.freeze

      # Committee document type codes and their printed long-form names. Note
      # DECL prints as "Statement" in BOTH languages in the source data.
      TYPE_CODES = %w[REC RES DECN ACT DECL].freeze
      TYPE_NAME_EN = {
        "REC" => "Recommendation", "RES" => "Resolution",
        "DECN" => "Decision", "ACT" => "Action", "DECL" => "Statement"
      }.freeze
      TYPE_NAME_FR = {
        "REC" => "Recommandation", "RES" => "Résolution",
        "DECN" => "Décision", "ACT" => "Action", "DECL" => "Statement"
      }.freeze
      # Printed type words that are not the canonical name of their code. BIPM
      # prints DECL as "Statement" in both languages, but a reference spells the
      # word out; without these the parser matched "Declaration" and then mapped
      # it to NO code, so the renderer emitted a corrupt "CGPM  1 (1971)".
      TYPE_WORD_ALIASES = {
        "Declaration" => "DECL", "Déclaration" => "DECL"
      }.freeze

      # Every printed type word (abbrev + English + French + alias) → code.
      TYPE_WORD_TO_CODE = TYPE_CODES.each_with_object({}) do |code, map|
        map[code] = code
        map[TYPE_NAME_EN[code]] = code
        map[TYPE_NAME_FR[code]] = code
      end.merge(TYPE_WORD_ALIASES).freeze

      # Shared attributes (flat). Booleans/strings carry no default so they stay
      # nil and drop from the serialized hash unless set.
      attribute :group, :string
      attribute :type_code, :string # REC/RES/DECN/ACT/DECL (avoids base `type`)
      attribute :number, :string    # may be hyphenated ("10-1") or nil
      attribute :year, :integer
      attribute :language, :string  # "E"/"F"; nil = language-neutral
      # Surface style of committee documents: "short" (abbreviated key form) vs
      # "long" (full type-word name). Defaults to "short" so it drops from the
      # canonical hash for the indexed primary form.
      attribute :form, :string, default: "short"
      # Metrologia journal fields. `volume` is NOT stored — it is exactly the
      # index key, so MetrologiaArticle derives it from `number` (the IANA
      # `registry` / IETF `series` pattern) rather than serializing both.
      attribute :issue, :string # may be alphanumeric ("1A")
      attribute :article, :string
      # SI Brochure fields.
      attribute :edition, :string   # "9e"
      attribute :version, :string   # "v3.01"
      attribute :years, :string     # "2019/2024"
      # SI Brochure appendix/derived variant: "Appendix 3", "Concise", "FAQ".
      attribute :variant, :string
      # Mise en pratique (MEP) fields.
      attribute :mep_code, :string    # "S1", "KUPRTM"
      attribute :report_code, :string # MEP report variant: "BIPM-2019/05"
      # Consultative-Committee guide kind ("MeP"/"RSI"); group + number reused.
      attribute :guide_kind, :string
      # Full-content "Appendix N [Annex N] Part N.M" tail shared by MEP + guide
      # primary-docidentifier forms (nil for the bare short docnumber spelling).
      # The same attributes carry the standoc bibdata <structuredidentifier>
      # components (appendix, annexid, part, subpart) — see the mapping notes
      # below. `subpart` is the inherited :string attribute, mapped in
      # `key_value` so it serializes for BIPM like `part` does.
      attribute :appendix, :string
      attribute :annex, :string
      attribute :part, :string

      # Attributes `Builder` derives `number` from for the families that have no
      # document number of their own. Excluding one of these has to clear
      # `number` too, or a wildcarded identifier would keep a stale index key —
      # the "reset the WHOLE cluster, not just the scalar" lesson CLAUDE.md
      # records for CSA's year and IEEE's year/month/day. `:volume` is listed
      # even though it is no longer an attribute: the base loop skips it, but
      # `exclude(:volume)` must still clear the key it derives from.
      NUMBER_SOURCE_ATTRIBUTES = %i[
        volume edition variant mep_code report_code
      ].freeze

      # Polymorphic type map for lutaml::Model key_value (de)serialization:
      # maps each subclass's polymorphic_name to its class name so a stored hash
      # rebuilds the correct identifier type via from_hash.
      BIPM_TYPE_MAP = {
        "pubid:bipm:committee-document" =>
          "Pubid::Bipm::Identifiers::CommitteeDocument",
        "pubid:bipm:meeting" => "Pubid::Bipm::Identifiers::Meeting",
        "pubid:bipm:metrologia-article" =>
          "Pubid::Bipm::Identifiers::MetrologiaArticle",
        "pubid:bipm:si-brochure" => "Pubid::Bipm::Identifiers::SiBrochure",
        "pubid:bipm:mep" => "Pubid::Bipm::Identifiers::Mep",
        "pubid:bipm:guide" => "Pubid::Bipm::Identifiers::Guide",
      }.freeze

      key_value do
        map "_type", to: :_type, polymorphic_map: BIPM_TYPE_MAP
        map "group", to: :group
        map "type_code", to: :type_code
        map "number", to: :number
        map "year", to: :year
        map "language", to: :language
        map "form", to: :form
        map "issue", to: :issue
        map "article", to: :article
        map "edition", to: :edition
        map "version", to: :version
        map "years", to: :years
        map "variant", to: :variant
        map "mep_code", to: :mep_code
        map "report_code", to: :report_code
        map "guide_kind", to: :guide_kind
        map "appendix", to: :appendix
        map "annex", to: :annex
        map "part", to: :part
        # The standoc bibdata <subpart> component: the second half of the
        # part-subpart dash form of `number`, and the explicit counterpart
        # the bibdata structured identifier names.
        map "subpart", to: :subpart
      end

      # Publisher is always "BIPM". A plain constant (not a `publisher` method)
      # so it doesn't shadow the inherited lutaml `publisher` attribute, which
      # would otherwise fail serialization type validation.
      PUBLISHER = "BIPM"

      # French connective before a committee acronym: "de la" for the (feminine)
      # CGPM, "du" for every other (masculine) committee.
      def self.french_connective(group)
        group == "CGPM" ? "de la" : "du"
      end

      # Resolve a historic committee name to the name the index keys.
      def self.normalize_group(token)
        name = token.to_s
        GROUP_ALIASES.fetch(name, name)
      end

      # Resolve a two-letter language code to the one-letter code BIPM prints.
      def self.normalize_language(token)
        return nil if token.nil?

        code = token.to_s
        LANGUAGE_ALIASES.fetch(code, code)
      end

      # --- Standoc bibdata structured identifier (issue #960) ---------------
      #
      # The BIPM standoc bibdata <structuredidentifier> names four components
      # in source XML spelling:
      #
      #   <appendix>3</appendix>  -> appendix  -> "A3"
      #   <annexid>4</annexid>    -> annex     -> ".4"
      #   <part>5</part>          -> part      -> "-5"
      #   <subpart>6</subpart>    -> subpart   -> "-6"
      #
      # Together with the base docnumber ("2") they compose the document
      # identifier "BIPM 2-5-6 A3.4": part and subpart are the dash forms of
      # the number, appendix and annexid the " A<n>.<m>" complement.
      #
      # Two of the four names have no attribute spelling of their own: `annex`
      # is Pubid's name for the bibdata `annexid` ({#annexid}/#annexid= and
      # the constructor keyword accept the bibdata spelling), and `subpart` is
      # the inherited :string attribute, mapped into this flavor's key_value
      # serialization. {#structured_identifier} reads the components back off
      # an identifier; {.from_structured_identifier} composes one from them.

      # Compose a BIPM identifier from the standoc bibdata
      # <structuredidentifier> components. For docnumber "2", appendix "3",
      # annexid "4", part "5" and subpart "6" the composed document identifier
      # is "BIPM 2-5-6 A3.4": +part+ and +subpart+ are the dash forms of the
      # number, +appendix+ and +annexid+ the " A<n>.<m>" complement.
      #
      # The components stay recorded on the identifier — +annexid+ in
      # {#annex}, +part+ and +subpart+ in their own attributes — so
      # {#structured_identifier} reads them back without loss. Any other
      # CommitteeDocument attribute (group:, type_code:, year:, language:,
      # form: ...) may be passed alongside; the group defaults to the BIPM
      # publisher.
      #
      # @param docnumber [String] the base document number
      # @param components [Hash] the four <structuredidentifier> components
      #   (appendix:, annexid:, part:, subpart:) and any other
      #   CommitteeDocument attribute
      # @return [Identifiers::CommitteeDocument]
      # @raise [ArgumentError] on a key no CommitteeDocument attribute names
      def self.from_structured_identifier(docnumber:, **components)
        appendix = components.delete(:appendix)
        annexid = components.delete(:annexid)
        part = components.delete(:part)
        subpart = components.delete(:subpart)
        number = dash_number(docnumber, part, subpart)
        attrs = { group: PUBLISHER, number: number, appendix: appendix,
                  annex: annexid, part: part, subpart: subpart }
        attrs = attrs.merge(components)
        Identifiers::CommitteeDocument.new(**attrs)
      end

      # The composed number of a structured identifier: the docnumber with
      # the part and subpart dash forms ("2-5-6").
      def self.dash_number(docnumber, part, subpart)
        [docnumber, part, subpart].compact.join("-")
      end
      private_class_method :dash_number

      # The standoc bibdata spells the annex complement `annexid`; accept that
      # spelling wherever the constructor takes attributes, as an alias of the
      # `annex` attribute — the same folding the base gives year/month/day.
      def self.normalize_init_attributes(attrs)
        return super unless attrs.is_a?(::Hash)

        attrs = attrs.dup
        fold_annexid_alias(attrs)
        super
      end

      def self.fold_annexid_alias(attrs)
        key = [:annexid, "annexid"].find { |name| attrs.key?(name) }
        return unless key

        value = attrs.delete(key)
        attrs[:annex] = value unless attrs.key?(:annex) || attrs.key?("annex")
      end
      private_class_method :fold_annexid_alias

      def long?
        form == "long"
      end

      # The bibdata <annexid> spelling of the {#annex} attribute (the second
      # half of the "A<n>.<m>" complement). Both spellings read and write the
      # same attribute; the serialized key stays `annex`.
      def annexid
        annex
      end

      def annexid=(value)
        self.annex = value
      end

      # The standoc bibdata <structuredidentifier> components of this
      # identifier, under the bibdata element names (values not set are
      # omitted):
      #
      #   id = Pubid::Bipm.parse("CIPM DECN 112 A3.5 (2022, F)")
      #   id.structured_identifier
      #   # => { docnumber: "112", appendix: "3", annexid: "5" }
      #
      # +docnumber+ is #number with the recorded part/subpart dash suffix
      # removed; a number parsed from the printed identifier keeps its dash
      # forms whole (a hyphenated BIPM number such as "101-1" is one document
      # number, not part 1 of 101), so it reads back as the docnumber when no
      # part or subpart is recorded.
      def structured_identifier
        {
          docnumber: structured_docnumber,
          appendix: appendix,
          annexid: annex,
          part: part,
          subpart: subpart,
        }.compact
      end

      # #number without the recorded part/subpart dash suffix (the inverse of
      # the dash-form composition in .from_structured_identifier).
      def structured_docnumber
        return nil if number.nil?

        suffix = [part, subpart].compact
        return number if suffix.empty?

        number.delete_suffix("-#{suffix.join('-')}")
      end
      private :structured_docnumber

      # BIPM keeps the publication year in its own `year` integer attribute
      # rather than the base `date` component, so the base #exclude's
      # :year->:date remap would nil the (unused) inherited `date` and leave
      # `year` intact. Clear `year` directly when either alias is excluded so
      # `matches?(row, ignore: [:year])` treats a partial (date-less) reference
      # as a year wildcard.
      def exclude(*args)
        result = super
        result.year = nil if args.include?(:year) || args.include?(:date)
        result.number = nil if number_derived_from_any?(args)
        result
      end

      def number_derived_from_any?(attributes)
        (attributes & NUMBER_SOURCE_ATTRIBUTES).any? do |name|
          respond_to?(name) && !public_send(name).nil?
        end
      end
      private :number_derived_from_any?

      # Basic string representation. Delegates to renderer.
      def to_s(**opts)
        render(format: :human, **opts)
      end

      # The SI Brochure and the full MEP / guide content forms print a leading
      # `BIPM ` from the renderer; `with_publisher: false` drops it. Committee,
      # meeting and Metrologia forms never print it, so they are unchanged.
      def publisher_prefixes
        [PUBLISHER]
      end

      # --- MR string / slug -------------------------------------------------
      #
      # `to_slug` is what consumers use as an output FILENAME, so every BIPM
      # identifier needs a non-empty, filename-safe, non-colliding MR. None of
      # the base ::Pubid::Identifier hooks work here unchanged, because BIPM
      # models each of them with its own flat attribute rather than the shared
      # component the base expects. Each override below says which.
      #
      # The number segment and the family discriminator are supplied per leaf
      # (`mr_number_with_part` / `mr_type`), because BIPM's six families share
      # no numbering.
      #
      # Three deliberate collapses — MR is a canonical DOCUMENT slug, so
      # alternate print spellings of one document share it (the URN already
      # collapses the first two): `form` (short vs long committee spelling) and
      # the MEP/Guide `appendix`/`annex`/`part` full-content tail are omitted,
      # while `language` is kept because the E and F records are distinct
      # documents upstream.

      # BIPM keeps its publisher in the PUBLISHER constant rather than the
      # inherited `publisher` attribute (which would fail type validation), so
      # the base hook — `publisher&.to_s` — is nil. The JIS/IANA shape.
      def mr_publisher
        PUBLISHER.downcase
      end

      # BIPM stores the publication year in its own :integer attribute rather
      # than a Components::Date, so the base hook reads an unset `date`.
      def mr_year
        year&.to_s
      end

      # BIPM's `edition` is a plain :string ("9e"), not a Components::Edition,
      # so the base hook's `edition.number` raises NoMethodError. SiBrochure
      # folds the edition into its own number segment instead.
      def mr_edition
        nil
      end

      # BIPM has a single `language` string, not the base's `languages`
      # collection.
      def mr_languages
        language&.to_s&.downcase
      end

      # BIPM uses its own `type_code` attribute rather than a typed_stage, so
      # the base hook is always nil; the leaves supply the discriminator.
      def mr_type
        nil
      end

      # Join the parts of a number segment into one filename-safe token.
      #
      # The sanitisation is by CHARSET, not an enumerated escape list, so a
      # field added later cannot leak an unsafe character: everything outside
      # [a-z0-9] collapses to `-`. BIPM needs at least three of those today —
      # a `/` (the MEP report code "BIPM-2019/05"), a space (the SI Brochure
      # variant "Appendix 3") and a `.` (the brochure version "v3.01"). The
      # dot matters beyond filename safety: Renderers::MrString joins SEGMENTS
      # with ".", so a dot inside one would break the documented segment
      # structure.
      #
      # Caveat: `-` is both the intra-segment join and a substitute, so two
      # different field splits could in principle produce one slug. That
      # cannot happen with today's grammar — none of `group`, `guide_kind`,
      # `mep_code`, `issue` or `article` admits a `-`, and `number`'s own
      # internal `-` ("10-1") is unambiguous because the `group` before it
      # cannot contain one. A future hyphen-bearing free-text field would
      # need a different join.
      def mr_slug(*parts)
        slug = parts.compact.map(&:to_s).reject(&:empty?).join("-").downcase
        slug = slug.gsub(/[^a-z0-9]+/, "-").gsub(/\A-+|-+\z/, "")
        slug unless slug.empty?
      end

      # Parse a BIPM identifier string into an identifier object.
      # @param identifier [String] the BIPM identifier string
      # @return [Identifier] the appropriate identifier object
      # @raise [Pubid::Errors::ParseError] if parsing fails
      def self.parse(identifier)
        unless identifier.is_a?(String)
          raise Pubid::Errors::InvalidInputError,
                Pubid::INPUT_NOT_A_STRING_MESSAGE
        end

        if identifier.length > Pubid::MAX_INPUT_LENGTH
          raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
        end

        identifier = ::Pubid.utf8_input(identifier)

        # Normalize legacy/docnumber-style spellings before parsing
        # (data/bipm/update_codes.yaml), mirroring Pubid::Ccsds / Pubid::Plateau.
        normalized = Core::UpdateCodes.apply(identifier, :bipm)
        parsed = Pubid::Parg::Model.bound(:bipm, normalized)
        Builder.build(parsed)
      end
    end
  end
end
