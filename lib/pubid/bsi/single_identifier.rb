# frozen_string_literal: true

module Pubid
  module Bsi
    # BSI base class. Canonical name Pubid::Bsi::Identifier; SingleIdentifier is a
    # back-compat alias (BSI's common ancestor — there is no Identifiers::Base).
    # Every concrete BSI identifier descends from it, so they are all
    # `is_a?(Pubid::Bsi::Identifier)` natively and get the shared polymorphic
    # `from_hash` (no facade needed).
    class Identifier < ::Pubid::Identifier
      def self.parse(string)
        unless string.is_a?(String)
          raise Pubid::Errors::InvalidInputError,
                Pubid::INPUT_NOT_A_STRING_MESSAGE
        end

        if string.length > Pubid::MAX_INPUT_LENGTH
          raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
        end

        string = ::Pubid.utf8_input(string)

        # Delegate to IEC for bare IEC identifiers. This handles IEC-specific
        # features like VAP suffixes (CSV, RLV, etc.) and consolidated
        # supplements (+AMD1:2001).
        if string.match?(/\bIEC\b/) &&
            (string.match?(/\s+(CSV|CMV|RLV|SER|EXV|PAC|PRV)\b/) ||
             string.match?(/\+AMD\d+:/) ||
             string.match?(/\+COR\d+:/))
          return Pubid::Iec.parse(string)
        end

        parsed = Pubid::Parg::Model.bound(:bsi, preparse(string))
        identifier = Builder.build(parsed)
        reject_base_less_national_annex(identifier, string)
        identifier
      end

      # `NA0008` / `NA 0008` / `NA0001-NA0006` — the grammar's bare `na` type
      # token followed by a number — parses into a NationalAnnex with no
      # base document. That abbreviated face is NOT a BSI designation: a BSI
      # national annex is always "NA to BS …" / "NA to BS EN …", carrying
      # the standard it annotates in `base`. The bare `NA<n>` token is the
      # AIA metric-series National Aerospace Standard ("NA0008", "NA 0132",
      # "NA0001-NA0006", pubid#936), owned by the aia flavour.
      #
      # Left building, a base-less annex rendered "NA to BS 0008", which
      # re-parses as a DIFFERENT identifier (an annex with base BS 0008) —
      # `parse(render(x)).to_hash != x.to_hash` (pubid#951). Rejected at
      # parse (the #727 shape ruling); the walk reaches a base-less annex
      # under the wrappers too ("NA0008 (all parts)", "NA 0008 Expert
      # Commentary", "NA0008+A1:2012"). from_hash stays open (stored-data
      # compatibility): no parse produces the shape, and no stored row
      # carries it.
      BASE_LESS_NATIONAL_ANNEX_MESSAGE =
        "the bare NA token with a number (e.g. \"NA0008\", \"NA 0008\") is " \
        "not a BSI designation: a BSI national annex is always \"NA to " \
        "BS …\" (the standard it annotates), and the bare NA<n> spelling " \
        "is the AIA metric-series National Aerospace Standard"

      def self.reject_base_less_national_annex(id, input)
        stack = [id]
        until stack.empty?
          node = stack.pop
          next unless node.is_a?(::Pubid::Identifier)

          if node.is_a?(Identifiers::NationalAnnex) && node.base.nil?
            raise Pubid::Errors::ParseError.new(
              BASE_LESS_NATIONAL_ANNEX_MESSAGE, nil,
              input: input, flavor: "bsi"
            )
          end

          # A wrapper's `base` and the members of an `identifiers`
          # collection (ConsolidatedIdentifier, AllParts); both slots are
          # declared lutaml attributes on the wrapper classes, and a leaf
          # resolves neither.
          stack << node.base if node.class.attributes.key?(:base)
          next unless node.class.attributes.key?(:identifiers)

          stack.concat(Array(node.identifiers))
        end
      end
      private_class_method :reject_base_less_national_annex

      # The document series that BSI cites with its `BSI` publisher prefix
      # in front (`BSI PAS 2031:2019`). `BS` is the British Standard series
      # itself and is never preceded by it.
      BSI_PREFIXED_SERIES = %w[PAS PD DD BIP].freeze

      # Series tokens whose `BSI `-prefixed spelling parses (the strip below
      # drops the prefix before the baked grammar runs). That is the
      # BSI_PREFIXED_SERIES plus `BS`: `BS` is never PRINTED with the prefix
      # by BSI itself, but external references do cite the British Standard
      # series as `BSI BS 5950` (pubid#644), so the prefixed spelling is
      # accepted on parse and normalizes to the canonical `BS 5950`. Render
      # never re-adds the prefix for `BS` — only BSI_PREFIXED_SERIES does.
      STRIPPABLE_SERIES = (BSI_PREFIXED_SERIES + %w[BS]).freeze

      BSI_PREFIX = /\ABSI\s+(?=(?:#{STRIPPABLE_SERIES.join('|')})\b)/

      # `BSI PAS 2031:2019` is the external spelling of `PAS 2031:2019`. The
      # prefix is not part of the identity, so it is dropped before the baked
      # grammar runs, and `to_s(with_publisher: true)` puts it back.
      def self.strip_bsi_prefix(string)
        string.sub(BSI_PREFIX, "")
      end

      # Everything Ruby does to the input before the baked grammar runs
      # (pubid#912 Tranche A): the prefix strip above, then the spelling
      # variants the grammar does not model. Each is the same document
      # printed another way, so the identity is unchanged and `to_s`
      # renders the canonical spelling.
      #
      # - `Bs 434:1931`: the lower-case series spelling of `BS`
      # - `BS ENISO 14951-10:1999`: the glued `EN ISO` copublisher tokens
      # - `NA+A1:2014 to BS EN1991-1-7:2006+A1:2014`: the glued `EN` of the
      #   catalogue's amendment-mapping national annex (pubid#1009), both
      #   `BS EN<digit>` and `BSEN<digit>` glued prints folded to `BS EN <digit>`
      # - `NA TO BS EN 1990-2:2026`: the upper-case `TO` of the national
      #   annex form (the grammar spells it `NA to BS EN …`)
      # - `BS EN 13445‐3:2021`: a typographic hyphen (U+2010 …) in a part
      #   separator
      # - `BS 236 1929`: the year separated by a space, no colon
      LOWER_CASE_SERIES = /\ABs\s+(?=\d)/
      GLUED_EN_ISO = /\ABS ENISO\s+(?=\d)/
      GLUED_EN = /\bBS\s*EN\s*(?=\d)/
      UPPER_CASE_NA_TO = /\ANA TO\s+(?=BS\b)/
      TYPOGRAPHIC_HYPHENS = "‐‑‒–−"
      SPACE_SEPARATED_YEAR = /\A(BS\s+\d+)\s+(\d{4})\z/

      # Tranche C — the residual catalogue spellings (pubid#912) that are the
      # same document printed another way onto a spelling the grammar reads:
      #
      # - `BS AU 50:Part 3:Section 1:1977` -> `BS AU 50-3-1:1977`
      # - `CP 327-404/402-50 (1951)` -> `CP 327-404, 402-50:1951`
      # - `BS ISO/IEC 29500 PARTS 1-4:2011` -> `BS ISO/IEC 29500-1-4:2011`
      # - `BS ISO/IEC 9075 1-4, 9-11, 13-14:2011` ->
      #   `BS ISO/IEC 9075-1-4-9-11-13-14:2011`
      # - `BS 866 (2R) parts 1 and 2:1940` -> `BS 866-(2R)-1 and 2:1940`
      # - `BS EN 60684-3-116 and 117:2003` ->
      #   `BS EN 60684-3-116 to 117:2003`
      # - `BS EN 100114-1/Issue 1:1994` -> `BS EN 100114-1/1:1994`
      # - `BS EN 17988:2024 Series Part 1-6` ->
      #   `BS EN 17988-1 to 6:2024`
      # - `PAS 1192-2 Corr 1 (03/13)` -> `PAS 1192-2:2013+C1:2013`
      AU_SECTION = /\A(BS AU\s+\d+):Part\s+([0-9A-Za-z.]+):Section\s+([0-9A-Za-z.]+)(:\d{4})\z/
      CP_RANGE_YEAR = /\A(CP\s+\d+(?:-\d+)?)\/(\d+(?:-\d+)?)\s+\((\d{4})\)\z/
      ISO_PARTS_WORD = /\A(BS ISO\/IEC\s+\d+)\s+PARTS\s+(\d+-\d+)(:\d{4})\z/
      ISO_PART_LIST = /\A(BS ISO\/IEC\s+\d+)\s+(\d+-\d+(?:,\s?\d+-\d+)+)(:\d{4})\z/
      REVISIONED_PARTS = /\A(BS(?:\s+[A-Z0-9]+)?\s+\d+)\s+\((\d+R)\)\s+parts\s+([0-9A-Za-z]+)\s+and\s+([0-9A-Za-z]+)(:\d{4})\z/
      CEN_PART_AND = /\A(BS EN(?: ISO)?\s+\d+(?:[-.]\d+)+)\s+and\s+(\d+)(:\d{4})\z/
      CEN_ISSUE = /\A(BS EN\s+\d+(?:[-.]\d+)*)\/Issue\s+(\d+)(:\d{4})\z/
      CEN_SERIES_PART = /\A(BS EN\s+\d+):(\d{4})\s+Series\s+Part\s+(\d+)-(\d+)\z/
      PAS_CORR_DATE = /\A(PAS\s+\d+(?:-\d+)*)\s+Corr\s+(\d+)\s+\((\d{2})\/(\d{2})\)\z/

      # Tranche D — the BSI catalogue rows of relaton-data-bsi#2 (the
      # owner-approved policy of pubid-grammar#226):
      #
      # * normalising folds onto a spelling the grammar reads:
      #   - `BS ISO/IEC 9945 (Pts 1-4):2003` -> `BS ISO/IEC 9945-1-4:2003`
      #   - `BS EN 50341 Parts 1-3:2001` -> `BS EN 50341-1-3:2001`
      #   - `BS ISO 26000:2010 + IWA 26:2017` ->
      #     `BS ISO 26000:2010 + BS IWA 26:2017`
      #   - `BS 2782-1:Methods 120A; 120B [...]:1990` ->
      #     `BS 2782-1:Methods 120A and 120B:1990`
      #   - a literal `[...]` catalogue elision marker is dropped
      #     (`BS A 266; A 267 [...]:1977` -> `BS A 266; A 267:1977`)
      # * the curated enumerated exceptions (pubid-grammar#226 "SPECIAL
      #   CASE"): the catalogue's product/form qualifiers, the `ITS MF-`
      #   typos and the joint designations whose canonical form the owning
      #   flavour reads (`ASIS/BSI` -> `BS`, the BS AU bundle's first
      #   designation, BS 7799's ISO twin, ...). Each is the same document
      #   printed another way, so the parse is normalising and `to_s`
      #   renders the canonical designation.
      ISO_PARTS_RANGE = /\A(BS ISO\/IEC\s+\d+)\s+\(Pts\s+(\d+-\d+)\)(:\d{4})\z/
      BS_EN_PARTS_RANGE = /\A(BS EN(?:\s+ISO)?\s+\d+)\s+Parts\s+(\d+-\d+)(:\d{4})\z/
      SET_IWA_MEMBER = /\A(BS .+\+ )(IWA\s+)/
      METHOD_LIST = /\A(BS \d+(?:-\d+)?:Methods )([0-9A-Z]+); ([0-9A-Z]+) \[\.\.\.\](:\d{4})\z/
      ELISION = /\s+\[\.\.\.\](?=:\d{4}\z)/

      CATALOGUE_EXCEPTIONS = {
        "ITS MF- BS 15000:2000" => "BS 15000:2000",
        "SET of 188 - BS EN 1991-1-2:2002 & NA" => "BS EN 1991-1-2:2002",
        "BS EN 1053:1996 (BS 2782-11:METHOD 1112B:1996)" => "BS EN 1053:1996",
        "BS EN ISO 8501-1:Supplement:2001" => "BS EN ISO 8501-1:2001",
        "BS EN 1794-2:2003 v1" => "BS EN 1794-2:2003",
        "BS ISO/IEC 14478-2:1998 v2" => "BS ISO/IEC 14478-2:1998",
        "BS EN 17549-2:2023 (CD-ROM)" => "BS EN 17549-2:2023",
        "BS ISO/IEC TR14496-9:2004 (CD-ROM)" => "BS ISO/IEC TR14496-9:2004",
        "BS EN 61000-3-3:2013+A2:2021 SET" => "BS EN 61000-3-3:2013+A2:2021",
        "BS EN ISO 19650-2:2018 & Revised NA" => "BS EN ISO 19650-2:2018",
        "PAS 78:2005 CD ROM Format" => "PAS 78:2005",
        "BS AU 140/1 1967 BS AU 48 1965" => "BS AU 140-1:1967",
        "BS ISO/IEC 27001:2005/BS 7799-2:2005" => "BS ISO/IEC 27001:2005",
        "ASIS/BSI BCM.01:2010" => "BS BCM.01:2010",
        "Advanced Access ISO/IEC 20000-1" => "ISO/IEC 20000-1",
        # Tranche E — the 78 catalogue product-form rows of the #912 §4.1
        # classification (pubid#912; pubid-grammar#226 "SPECIAL CASE" for the
        # remaining format/media qualifiers). Each is a standard designation
        # with a catalogue packaging or marketing tail that the BSI fetcher's
        # designator cleanup strips before parsing (relaton-fetch
        # Build.designator_of); the exact printed ids are curated here so the
        # raw catalogue string also parses to the base designation. The three
        # remaining product-form rows (BS 5499-11:2002 (AMD 16783), PD ISO
        # 22000:2018 Handbook, PD ISO 45001:2018 Handbook) were pinned as
        # testsuite negatives until the graduation round moved them to pass;
        # the fetcher cleanup strips the same tails at crawl time.
        # parenthesised product/format qualifier (42)
        "BS 1339-2:2009 (CD-ROM)" => "BS 1339-2:2009",
        "BS 25999-1:2006 (Spanish) (Paperback)" => "BS 25999-1:2006 (Spanish)",
        "BS 25999-1:2006 (USA Edition)" => "BS 25999-1:2006",
        "BS 25999-2:2007 (Spanish) (Paperback)" => "BS 25999-2:2007 (Spanish)",
        "BS 25999-2:2007 (USA Edition)" => "BS 25999-2:2007",
        "BS 5261C:2005 (Pack of 10)" => "BS 5261C:2005",
        "BS 5261C:2005 (Pack of 100 laminated)" => "BS 5261C:2005",
        "BS 5261C:2005 (Pack of 20)" => "BS 5261C:2005",
        "BS 5261C:2005 (Pack of 50)" => "BS 5261C:2005",
        "BS 5983-6:1983 (AS ISO 6811:1983)" => "BS 5983-6:1983",
        "BS 6068-5.24:1999 (AS ISO 14669:1999)" => "BS 6068-5.24:1999",
        "BS 7000-6:2005 (large print version)" => "BS 7000-6:2005",
        "BS 7255:2001 (UPDATED POCKET BOOK A6)" => "BS 7255:2001",
        "BS 7255:2001 (pocket book a6)" => "BS 7255:2001",
        "BS 7799 User Desktop Version (A5 PK5)" => "BS 7799",
        "BS 8541-2:2011 (CD-ROM)" => "BS 8541-2:2011",
        "BS EN 50341 Parts 1-3:2001 (CD-ROM)" => "BS EN 50341-1-3:2001",
        "BS EN 50361:2001 (CAD files)" => "BS EN 50361:2001",
        "BS EN 60118-6:1999 (Edition 2)" => "BS EN 60118-6:1999",
        "BS EN 61158-6:2004 (CD-ROM)" => "BS EN 61158-6:2004",
        "BS EN 61850-7-3:2011+A1:2020 (CD-ROM)" => "BS EN 61850-7-3:2011+A1:2020",
        "BS EN 61850-7-4:2010+A1:2020 (CD-ROM)" => "BS EN 61850-7-4:2010+A1:2020",
        "BS EN ISO 13628-4:2010 (CD-ROM)" => "BS EN ISO 13628-4:2010",
        "BS EN ISO 15223-1:2016 (CD-ROM)" => "BS EN ISO 15223-1:2016",
        "BS EN ISO 15223-1:2021+A1:2025 (CD-ROM+PDF)" => "BS EN ISO 15223-1:2021+A1:2025",
        "BS EN ISO 19011:2002 (A5 Laminated)" => "BS EN ISO 19011:2002",
        "BS EN ISO 19011:2002 (A5 VERSION)" => "BS EN ISO 19011:2002",
        "BS EN ISO 4413:2010 (CD-ROM)" => "BS EN ISO 4413:2010",
        "BS EN ISO 5943:2006 (EDTN 1)" => "BS EN ISO 5943:2006",
        "BS EN ISO 9001:2000 (A5 Laminated)" => "BS EN ISO 9001:2000",
        "BS EN ISO 9001:2008 (A5 Laminated)" => "BS EN ISO 9001:2008",
        "BS IEC 61691-1-1:2004 (CD-ROM)" => "BS IEC 61691-1-1:2004",
        "BS IEC 61691-4:2004 (CD ROM)" => "BS IEC 61691-4:2004",
        "BS IEC 61691-5:2004 (CD ROM)" => "BS IEC 61691-5:2004",
        "BS ISO 12640-3:2007 (CD-ROM)" => "BS ISO 12640-3:2007",
        "BS ISO 12640-5:2013 (CD-ROM)" => "BS ISO 12640-5:2013",
        "BS ISO 6811:1998 (AS BS 5983-6:1983)" => "BS ISO 6811:1998",
        "BS ISO/IEC 15948:2004 (CD-ROM)" => "BS ISO/IEC 15948:2004",
        "BS ISO/IEC 1989:2014 (CD-ROM)" => "BS ISO/IEC 1989:2014",
        "BS ISO/IEC 9075-9:2001 (CD-ROM)" => "BS ISO/IEC 9075-9:2001",
        "BS ISO/IEC 9945 (Pts 1-4):2003 (CD-ROM)" => "BS ISO/IEC 9945-1-4:2003",
        "PAS 79:2007 (Hard Copy)" => "PAS 79:2007",
        # trailing SET / - SET (set product) (13)
        "BS 1006:B01C:LFS4:1990 - SET" => "BS 1006:B01C:LFS4:1990",
        "BS 2059/1:1957 - SET" => "BS 2059/1:1957",
        "BS 2059/2:1957 - SET" => "BS 2059/2:1957",
        "BS 2059/3:1957 - SET" => "BS 2059/3:1957",
        "BS 3999-5:1990 - SET" => "BS 3999-5:1990",
        "BS 7671:2018+A4:2026 - SET" => "BS 7671:2018+A4:2026",
        "BS 8895 Series - SET" => "BS 8895",
        "BS EN 60384-20:1999 - SET" => "BS EN 60384-20:1999",
        "BS EN 60512-11-8:1999 - SET" => "BS EN 60512-11-8:1999",
        "BS EN 61196-3:1999 - SET" => "BS EN 61196-3:1999",
        "BS EN ISO 15755:2000 - SET" => "BS EN ISO 15755:2000",
        "BS ISO 15360-1:2000 - SET" => "BS ISO 15360-1:2000",
        "BS ISO/IEC 17799 GERMAN - SET" => "BS ISO/IEC 17799",
        # trailing product-form / marketing words (23)
        "BS 308 Students Edition" => "BS 308",
        "BS 5499 CD-ROM" => "BS 5499",
        "BS 8800 HEALTH SAFETY ELECTRONIC BOOK" => "BS 8800",
        "BS 8888:2002 CD-ROM" => "BS 8888:2002",
        "BS 8888:2013 CDROM" => "BS 8888:2013",
        "BS 8888:2017 CDROM" => "BS 8888:2017",
        "BS EN 1794-2:2003 Version 1" => "BS EN 1794-2:2003",
        "BS EN 20105-A02:1994 Grey Colour Scales" => "BS EN 20105-A02:1994",
        "BS EN 20105-A03:1994 Colour Scale" => "BS EN 20105-A03:1994",
        "BS EN ISO 15223-1:2021+A1:2025 CD-ROM" => "BS EN ISO 15223-1:2021+A1:2025",
        "BS ISO 55000 Series Kit" => "BS ISO 55000",
        "BS ISO 55000:2014 Combined IAM" => "BS ISO 55000:2014",
        "BS ISO/IEC 14478-2:1998 Version 2" => "BS ISO/IEC 14478-2:1998",
        "BS ISO/IEC 14651:2001 CD-ROM" => "BS ISO/IEC 14651:2001",
        "PAS 233:2021 Congolese French" => "PAS 233:2021",
        "PAS 234:2021 Congolese French" => "PAS 234:2021",
        "PAS 235:2022 Congolese French" => "PAS 235:2022",
        "PAS 78:2005 Audio format" => "PAS 78:2005",
        "PAS 78:2005 Easyread Format" => "PAS 78:2005",
        "PAS 78:2005 Large Print" => "PAS 78:2005",
        "PAS 78:2006 WELSH TRANSLATION" => "PAS 78:2006",
        "PAS 9980:2022 - Digital" => "PAS 9980:2022",
        "PAS 9980:2022 - Hardcopy" => "PAS 9980:2022",
        # graduated from the testsuite negative ledger (pubid-testsuite round)
        "BS 5499-11:2002 (AMD 16783)" => "BS 5499-11:2002",
        "PD ISO 22000:2018 Handbook" => "PD ISO 22000:2018",
        "PD ISO 45001:2018 Handbook" => "PD ISO 45001:2018",
      }.freeze

      def self.preparse(string)
        string = strip_bsi_prefix(string)
        return CATALOGUE_EXCEPTIONS[string] if CATALOGUE_EXCEPTIONS.key?(string)

        string = string.sub(LOWER_CASE_SERIES, "BS ")
        string = string.sub(GLUED_EN_ISO, "BS EN ISO ")
        string = string.sub(GLUED_EN, "BS EN ")
        string = string.sub(UPPER_CASE_NA_TO, "NA to ")
        string = string.tr(TYPOGRAPHIC_HYPHENS, "-----")
        string = string.sub(SPACE_SEPARATED_YEAR, "\\1:\\2")
        string = string.sub(AU_SECTION) { "#{$1}-#{$2}-#{$3}#{$4}" }
        string = string.sub(CP_RANGE_YEAR) { "#{$1}, #{$2}:#{$3}" }
        string = string.sub(ISO_PARTS_WORD) { "#{$1}-#{$2}#{$3}" }
        string = string.sub(ISO_PART_LIST) do
          base, list, year = $1, $2, $3
          "#{base}-#{list.gsub(/, ?/, '-')}#{year}"
        end
        string = string.sub(REVISIONED_PARTS) { "#{$1}-(#{$2})-#{$3} and #{$4}#{$5}" }
        string = string.sub(CEN_PART_AND) { "#{$1} to #{$2}#{$3}" }
        string = string.sub(CEN_ISSUE) { "#{$1}/#{$2}#{$3}" }
        string = string.sub(CEN_SERIES_PART) { "#{$1}-#{$3} to #{$4}:#{$2}" }
        string = string.sub(PAS_CORR_DATE) { "#{$1}:20#{$4}+C#{$2}:20#{$4}" }
        string = string.sub(ISO_PARTS_RANGE) { "#{$1}-#{$2}#{$3}" }
        string = string.sub(BS_EN_PARTS_RANGE) { "#{$1}-#{$2}#{$3}" }
        string = string.sub(SET_IWA_MEMBER, '\1BS \2')
        string = string.sub(METHOD_LIST) { "#{$1}#{$2} and #{$3}#{$4}" }
        string.sub(ELISION, "")
      end

      # `with_publisher: false` drops only a real `BSI` prefix
      # (`BSI Flex 1888` -> `Flex 1888`). `BS` in `BS 8611:2016` is the
      # British Standard series, part of the designation, and stays.
      def publisher_prefixes
        ["BSI"]
      end

      # `with_publisher: true` renders the external form of a PAS / PD / DD /
      # BIP document, with the `BSI` prefix in front. Every other form already
      # starts with its publisher (`BS`, `BSI Flex`), or with a token that
      # BSI does not prefix, and is left as it is.
      def to_s(**opts)
        rendered = super
        return rendered unless opts[:with_publisher] == true

        plain = rendered.gsub(%r{</?span[^>]*>}, "")
        return rendered unless BSI_PREFIXED_SERIES.include?(plain[/\A\S+/])

        prefix = "BSI"
        prefix = %(<span class="publisher">#{prefix}</span>) if opts[:annotated]
        "#{prefix} #{rendered}"
      end

      attribute :publisher, Bsi::Components::Publisher, default: -> {
        Bsi::Components::Publisher.new(body: "BS")
      }
      attribute :prefix, :string # Specialized prefix (A, AU, C, M, 2A, etc.)
      attribute :flex_prefix, :string # Flex type prefix (CECC, E9111, M, etc.)
      # `number`/`part`/`subpart` are plain strings, not Bsi::Components::Code:
      # BSI never populates a field of that component beyond `value`. This class
      # body is the sole home of Pubid::Bsi::Identifier (bsi/identifier.rb is a
      # comment-only load stub), so declaring here is safe - every subclass body
      # opens after it has run. `second_number` keeps the component type: it is
      # not one of the three attributes the shared base declares.
      attribute :number, :string
      attribute :iteration, :string # For bracket notation like 1000[9]
      attribute :part, :string
      attribute :subpart, :string
      attribute :second_number, Bsi::Components::Code # For collections like PAS 2035/2030
      # The shared component, not Bsi::Components::Date: the adoption wrappers
      # (AdoptedEuropeanNorm, AdoptedInternationalStandard) delegate `date` to
      # the foreign identifier they wrap, whose date is a plain
      # ::Pubid::Components::Date — the empty BSI subclass rejected it and
      # to_hash/from_hash raised on every "BS EN …"/"BS ISO …" (pubid#379,
      # the same shape as the bsi-set-cross-flavor-type fix).
      attribute :date, ::Pubid::Components::Date
      attribute :stage, Pubid::Components::Stage
      # Shared Type too: the leaf builders reach for ::Pubid::Components::Type
      # (e.g. a default materialized from self.type), which the empty BSI
      # subclass rejected — "BIP 2225:2022" et al. failed to_hash on `type`.
      attribute :type, ::Pubid::Components::Type
      attribute :typed_stage, Pubid::Components::TypedStage
      attribute :edition, :string
      attribute :month, :integer
      attribute :translation_lang, :string
      attribute :translation_upper, :string
      attribute :explicit_prefix, :boolean, default: -> { false }
      attribute :explicit_publisher, :boolean, default: -> { false }
      attribute :space_separated_part, :boolean, default: -> { false }
      # pubid#912 — the facets the withdrawn catalogue prints between the
      # number and the date. All are printed spellings the grammar captures
      # verbatim and the renderers replay; none is an identity-bearing
      # component (see the renderer for the exact faces).
      attribute :supplement_code, :string # BS 1374/K:1972 -> "K"
      attribute :print_code, :string # BS 1006:B02:1985 -> "B02", BS 4114 CI:1967 -> "CI"
      attribute :print_code_sep, :string # ":" or " "
      attribute :revision, :string # BS 1048-(1R):1942 -> "1R"
      attribute :revision_sep, :string # "-" or " "
      attribute :dotted_part, :boolean, default: -> { false } # BS 6002.2:2007
      attribute :slash_subpart, :string # pubid#912 Tranche B: "BS 1673-5/5.1:1963" -> "/5.1"
      # The reaffirmation marker "(R2004)"/"(R12)" — the printed digits,
      # kept verbatim. Declared here because the plain BS series carries it
      # too (pubid#912); the adoption wrappers read the same attribute.
      attribute :reaffirmation_year, :string

      def self.reaffirmation_attributes
        %i[reaffirmation_year]
      end

      def <=>(other)
        return nil unless other.is_a?(Pubid::Bsi::Identifier)

        # Compare by number first
        num_cmp = number.to_s <=> other.number.to_s
        return num_cmp unless num_cmp.zero?

        # Then by part
        part_cmp = (part || "0").to_s <=> (other.part || "0").to_s
        return part_cmp unless part_cmp.zero?

        # Then by date
        if date && other.date
          date.to_s <=> other.date.to_s
        elsif date
          1
        elsif other.date
          -1
        else
          0
        end
      end

      # Annex F series groupings per "Rules for the structure and drafting
      # of UK standards" (BSI, 2017), F.1.3-F.1.5. Each maps a `prefix`
      # token to the broader series category.
      SERIES_CATEGORIES = {
        # F.1.3 Automobile
        "AU" => :automotive,
        # F.1.4 Aerospace
        "A" => :aerospace, "B" => :aerospace, "C" => :aerospace,
        "F" => :aerospace, "G" => :aerospace, "HC" => :aerospace,
        "L" => :aerospace, "S" => :aerospace, "SP" => :aerospace,
        "X" => :aerospace, "M" => :aerospace, "TA" => :aerospace,
        "2A" => :aerospace, "2B" => :aerospace, "2C" => :aerospace,
        "2F" => :aerospace, "2G" => :aerospace, "2HC" => :aerospace,
        "2HR" => :aerospace, "2L" => :aerospace, "2M" => :aerospace,
        "2S" => :aerospace, "2SP" => :aerospace, "2TA" => :aerospace,
        "2X" => :aerospace, "3A" => :aerospace, "3B" => :aerospace,
        "3F" => :aerospace, "3G" => :aerospace, "3HR" => :aerospace,
        "3J" => :aerospace, "3L" => :aerospace, "3S" => :aerospace,
        "3TA" => :aerospace, "4F" => :aerospace, "4L" => :aerospace,
        "4S" => :aerospace, "5S" => :aerospace, "7S" => :aerospace,
        # F.1.5 Marine
        "MA" => :marine, "PL" => :marine, "QC" => :marine,
      }.freeze

      # Series accessor — semantically named alias for `prefix` per
      # issue #252. Returns the prefix token (e.g., "AU", "MA", "2A").
      def series
        prefix
      end

      # Series category — one of :automotive, :aerospace, :marine, or nil
      # when the identifier doesn't carry a recognized Annex F prefix.
      def series_category
        SERIES_CATEGORIES[prefix.to_s] if prefix
      end

      def automotive?
        series_category == :automotive
      end

      def aerospace?
        series_category == :aerospace
      end

      def marine?
        series_category == :marine
      end
    end

    # Backward-compatible alias: BSI's base class is Pubid::Bsi::Identifier.
    # Concrete types declared as `< SingleIdentifier` continue to work.
    SingleIdentifier = Identifier
  end
end
