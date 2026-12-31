# frozen_string_literal: true

module Pubid
  module Iso
    # Applies pre-parse normalizations to ISO identifier strings, then dispatches
    # to the parser/builder. Handles Cyrillic (Russian) translations, legacy
    # update_codes regex rewrites, and the DAD/FDAM pattern that the PEG
    # parser cannot recognize because it treats "/" as a copublisher separator.
    class Normalizer
      DAD_PATTERN = /^(.+?)\/(F?DAD)\s+(\d+)(?::(\d{4}))?$/

      # ---- The reseller print tails (issue #918) -------------------------

      # "(R07)" / "(R2004)" reaffirmation tail, with the edition it can
      # follow or be followed by ("ISO 10086-1:2000 (R05) Ed 1",
      # "ISO 15605:2000 Ed 1 (R10)", "ISO/IEC GUIDE28:2004 (R10)Ed 2").
      # The digits are the printed ones, kept verbatim (the BSI precedent).
      REAFFIRMATION_PATTERN = %r{
        \A(?<base>.+?)\s*\(R(?<year>\d{2}|\d{4})\)\s*
        (?<tail>(?:Ed\.?|ED|Edition)\s*\d+)?\s*\z
      }x

      # The consolidated-amendment tail: "+A1:2017" (the reseller's
      # abbreviation of the IEC "+AMD1:2017" convention), one or more
      # layers; "+AMD1:2017" and "+C1:2018" are accepted beside it.
      CONSOLIDATED_PATTERN = %r{
        \A(?<base>.+?)(?<tail>(?:\+[AC](?:MD|OR)?\s*\d+(?::\d{4})?)+)\z
      }x

      # The reseller's space-attached supplement chain with a parenthesised
      # month/year: "ISO/IEC 14443-2 AMD 1 CORR 1 (11/07)" and
      # "ISO/IEC Guide 98-3 SUPP1 (11/08)". The chain tokens map onto the
      # grammar's supplement abbreviations (AMD -> Amd, CORR -> Cor,
      # SUPP -> Suppl) and the half-date onto the month+year date the
      # grammar already reads.
      HALF_DATE_CHAIN_PATTERN = %r{
        \A(?<base>.+?)\s+
        (?<chain>(?:(?:AMD|CORR|COR|SUPP|SUP|ADD)\s*\d+\s*)+)
        \( (?<month>0[1-9]|1[0-2]) / (?<year>\d{2}) \)\s*\z
      }xi

      CHAIN_TOKENS = {
        "AMD" => "Amd",
        "CORR" => "Cor",
        "COR" => "Cor",
        "SUPP" => "Suppl",
        "SUP" => "Suppl",
        "ADD" => "Add",
      }.freeze

      CATALOGUE_FOLDS = {
        "ISO/IEC 55002 Advanced Access" => "ISO/IEC 55002",
        "ISO/IEC 55001 Advanced Access" => "ISO/IEC 55001",
        "Advanced Access ISO/IEC 20000-1" => "ISO/IEC 20000-1",
        "ISO 10303-108:2005 CD-ROM Ed 1" => "ISO 10303-108:2005",
        "ISO/IEC 27001:2022 - SME" => "ISO/IEC 27001:2022",
        "ISO/IEC T0-4:2010 Ed 1" => "ISO/IEC TR 0-4:2010",
        "ISO/IEC T2:2012 ED1" => "ISO/IEC TR 2:2012",
        "ISO 22301 Features and benefits-2016" => "ISO 22301",
        "ISO 9001:2000 Insight Guidance CD" => "ISO 9001:2000",
      }.freeze

      class << self
        # Apply all normalizations to an identifier string and return the
        # parsed identifier object.
        # @param identifier [String]
        # @return [Pubid::Iso::Identifier]
        def apply(identifier)
          identifier = CATALOGUE_FOLDS.fetch(identifier, identifier)
          if (match = identifier.match(DAD_PATTERN))
            parse_dad_pattern(match)
          else
            parse_with_tail_patterns(identifier)
          end
        end

        private

        # The reseller print tails (issue #918) ahead of the ordinary route.
        def parse_with_tail_patterns(identifier)
          if (match = identifier.match(REAFFIRMATION_PATTERN))
            parse_reaffirmed(match)
          elsif (match = identifier.match(CONSOLIDATED_PATTERN))
            parse_consolidated(match)
          elsif (match = identifier.match(HALF_DATE_CHAIN_PATTERN))
            parse_half_date_chain(match)
          else
            parse_with_normalizations(identifier)
          end
        end

        # The ordinary route: update codes, Cyrillic decode, then the
        # baked grammar and the builder.
        def parse_with_normalizations(identifier)
          normalized = Core::UpdateCodes.apply(identifier, :iso)
          normalized = normalize_cyrillic(normalized)
          parse_with_builder(normalized)
        end

        # "(R07)": parse the designation without the marker, then carry the
        # printed digits on the `reaffirmation_year` attribute.
        def parse_reaffirmed(match)
          base = match[:base].strip
          tail = match[:tail].to_s.strip
          string = tail.empty? ? base : "#{base} #{tail}"
          identifier = parse_with_normalizations(string)
          identifier.reaffirmation_year = match[:year]
          identifier
        end

        # "+A1:2017": parse the base designation, then build the
        # consolidated identifier from the base member and the amendment /
        # corrigendum members the tail names.
        def parse_consolidated(match)
          base = parse_with_normalizations(match[:base].strip)
          members = match[:tail].scan(/\+([AC])(?:MD|OR)?\s*(\d+)(?::(\d{4}))?/)
            .map do |kind, number, year|
            klass = kind == "A" ? Identifiers::Amendment : Identifiers::Corrigendum
            date = Pubid::Components::Date.new(year: year) if year
            klass.new(number: number, date: date)
          end

          Identifiers::ConsolidatedIdentifier.new(identifiers: [base] + members)
        end

        # "ISO/IEC 14443-2 AMD 1 CORR 1 (11/07)": rewrite the space-attached
        # chain as the grammar's slash chain and the half-date as the
        # grammar's month+year date, then parse the canonical form.
        def parse_half_date_chain(match)
          chain = match[:chain].scan(/(AMD|CORR|COR|SUPP|SUP|ADD)\s*(\d+)/i)
            .map do |token, number|
            "#{CHAIN_TOKENS.fetch(token.upcase)} #{number}"
          end.join("/")
          year = expand_two_digit_year(match[:year])
          normalized = "#{match[:base].strip}/#{chain}:#{year}-#{match[:month]}"
          parse_with_normalizations(normalized)
        end

        # A two-digit year in the reseller's "(MM/YY)" print: 00-30 are the
        # 2000s (the current catalogue's span), 31-99 the 1900s.
        def expand_two_digit_year(year)
          yy = year.to_i
          (yy <= 30 ? 2000 : 1900) + yy
        end

        def parse_with_builder(string)
          parsed = Pubid::Parg::Model.bound(:iso, string)
          Pubid::Iso.builder.build(parsed)
        end

        # Normalize Cyrillic (Russian) ISO identifiers to Latin equivalents.
        # ИСО = ISO, МЭК = IEC, Руководство/Руководства = Guide,
        # ОПМС = FDIS, ПМС = DIS, ТО = TR, ТС = TS.
        # @return [String]
        def normalize_cyrillic(identifier)
          return identifier unless identifier.match?(/[а-яА-Я]/)

          normalized = identifier.dup
          # Remove inline comments (Russian style comments with #)
          normalized = normalized.gsub(/\s*#\s*.*$/, "")
          # Translate Russian abbreviations (order matters: longer first)
          normalized = normalized.gsub("Руководства", "GUIDE")
          normalized = normalized.gsub("Руководство", "GUIDE")
          normalized = normalized.gsub("ИСО/МЭК", "ISO/IEC")
          normalized = normalized.gsub("ИСО/ОПМС", "ISO/FDIS")
          normalized = normalized.gsub("ИСО/ПМС", "ISO/DIS")
          normalized = normalized.gsub("ИСО/ТО", "ISO/TR")
          normalized = normalized.gsub("ИСО/ТС", "ISO/TS")
          normalized = normalized.gsub("ИСО", "ISO")
          normalized = normalized.gsub("МЭК", "IEC")
          # Standalone Cyrillic stage abbreviations (after publisher replacements)
          normalized = normalized.gsub("ТО", "TR")
          normalized = normalized.gsub("ТС", "TS")
          normalized = normalized.gsub("ОПМС", "FDIS")
          normalized = normalized.gsub("ПМС", "DIS")
          normalized.strip
        end

        # Parse the DAD/FDAM pattern manually. The parser fails because it
        # treats "/" as a copublisher separator.
        # Pattern: "ISO 2631/DAD 1" or "ISO 2553/DAD 1:1987"
        def parse_dad_pattern(match)
          base_str = match[1]          # "ISO 2631" or "ISO 2553"
          stage_abbr = match[2]        # "DAD" or "FDAD"
          supplement_number = match[3] # "1"
          supplement_year = match[4]   # "1987" or nil

          base_parsed = Pubid::Parg::Model.bound(:iso, base_str)
          base = Pubid::Iso.builder.build(base_parsed)

          addendum = Identifiers::Addendum.new
          addendum.base = base
          addendum.number = supplement_number
          addendum.date = Pubid::Components::Date.new(year: supplement_year) if supplement_year

          typed_stage = Pubid::Iso.locate_stage(stage_abbr)
          addendum.typed_stage = typed_stage
          addendum.stage = typed_stage.to_stage
          addendum.type = typed_stage.to_type

          addendum
        end
      end
    end
  end
end
