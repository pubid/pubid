# frozen_string_literal: true

module Pubid
  module CenCenelec
    class Builder < Pubid::Builder::Base
      def self.build(parsed_data)
        new.build(parsed_data)
      end

      def build(data)
        data = flatten_array(data) if data.is_a?(Array)

        # Store data for access in cast method
        @data = data

        # Check if this is a fragment identifier (AMD + FRAG)
        if data[:fragment_number]
          return build_fragment_identifier(data)
        end

        # "TR" is a CEN or CLC technical report ("CEN/TR", "CLC/TR") — the
        # EN publisher never carries it (pubid ruling 2026-10-13).
        if data[:type].to_s == "TR" && %w[EN].include?(data[:publisher].to_s)
          raise Pubid::Errors::ParseError,
                "\"EN\" cannot be \"TR\": a technical report is \"CEN/TR\" or \"CLC/TR\""
        end

        guard_hd_faces!(data)

        # Every base document (an adopted norm, an ENV adoption, a plain
        # identifier) goes through the same supplement wrapping. The adopted
        # branches used to return early, so "CEN ISO/TS 21003-7:2008/A1:2010"
        # lost its "/A1:2010".
        base = build_base_document(data)

        if (run = supplement_run(data)).any?
          build_supplement_run(base, run)
        else
          base
        end
      end

      private

      # The document that the supplements of +data+ apply to, or the whole
      # identifier when there are no supplements.
      def build_base_document(data)
        # Check if this is an adopted identifier (EN ISO, EN IEC, etc.)
        if data[:adopted_string]
          # Special case: ENV can adopt ISO/IEC standards
          if data[:publisher]&.to_s == "ENV"
            return build_env_adopted_identifier(data)
          end

          return build_adopted_identifier(data)
        end

        # Implicit adoption: when an EN has no explicit "IEC" prefix but
        # the number falls in the IEC range (60000-79999), treat it as an
        # adoption of the corresponding IEC standard. The lower ISO-only
        # range (1-59999) is intentionally NOT mapped here — too many
        # existing CEN publications (EN Guide N, EN N as a real CEN-assigned
        # number) would change type. Callers who want explicit adoption
        # can still write "EN ISO 12345".
        # (https://github.com/pubid/pubid/issues/249)
        # Skip when parts are present — they would be lost when we rebuild
        # the identifier from just the base number — and when supplements
        # are present, which the adoption used to drop the same way.
        if data[:publisher]&.to_s == "EN" && data[:parts].to_a.empty? &&
            !supplements?(data) &&
            (adopted = build_implicit_adoption(data))
          return adopted
        end

        # Determine identifier class using the module's lookup helpers
        base_data = data.except(:supplements)
        klass = range_or_sheet_klass(base_data) || locate_identifier_klass(base_data)
        identifier = klass.new
        assign_attributes(identifier, base_data)
        identifier
      end

      # The wave-2 faces own their identifier classes (owner ruling: new
      # identifiers get classes, not attribute-stuffing on the base): the
      # sheet range ("EN 60684-3-100 kuni 105:2002"), the IEC sheet on an
      # EN adoption ("EN 60695-2-1/0:2001") and the slash-run bundle
      # ("EN 116205/116206/116204:2005"). A range or sheet designation
      # selects its class wherever the grammar read it.
      def range_or_sheet_klass(data)
        if data[:range_end]
          Identifiers::SheetRange
        elsif data[:sheet_number]
          Identifiers::SheetIdentifier
        elsif Array(data[:bundle_numbers]).any?
          Identifiers::BundledIdentifier
        end
      end

      def supplements?(data)
        supplement_run(data).any?
      end

      # The sheet column and the dotted part are the harmonization document's
      # own faces: the grammar reads them wherever they stand (it models the
      # printed surface), so the model states where they belong — the same
      # guard "EN cannot be TR" is.
      def guard_hd_faces!(data)
        return if data[:publisher].to_s == "HD"

        # pubid#912 — a CEN technical specification may carry a dotted part
        # ("DD CEN/TS 13001-3.1:2004"): 13001-3.1 is a real designation and
        # the dot is that TS's own part face, not a harmonization document's.
        return if data[:type].to_s == "TS"

        if data[:sheet]
          raise Pubid::Errors::ParseError,
                "\"#{data[:publisher]}\" cannot carry a sheet: the sheet column " \
                "belongs to a harmonization document (\"HD 120 S1:2003\")"
        end

        return unless dotted_part?(data)

        raise Pubid::Errors::ParseError,
              "\"#{data[:publisher]}\" cannot carry a dotted part: the dotted " \
              "part belongs to a harmonization document (\"HD 21.11 S1:2001\")"
      end

      def dotted_part?(data)
        Array(data[:parts]).any? { |part| part[:part_separator].to_s == "." }
      end

      # The supplement run of +data+ in printed order, each item carrying its
      # own separator: "+" bundles, "/" stands alone.
      def supplement_run(data)
        return [] unless data[:supplements]

        Array(data[:supplements]).filter_map do |entry|
          supp = entry.is_a?(Hash) && entry.key?(:supplement) ? entry[:supplement] : entry
          next unless supp.is_a?(Hash)

          separator = if supp[:amd_sep_plus]
                        "+"
                      elsif supp[:amd_sep_slash]
                        "/"
                      end
          next unless separator

          if supp[:amd_number]
            { type: :amendment, separator: separator,
              number: present_string(supp[:amd_number]),
              year: present_string(supp[:amd_year]) }
          else
            { type: :corrigendum, separator: separator,
              number: present_string(supp[:cor_number]),
              year: present_string(supp[:year]),
              month: present_string(supp[:month]) }
          end
        end
      end

      # Build the run left to right, as it prints: a "+" item joins the
      # consolidated bundle of the document before it, a "/" item wraps that
      # document as a standalone amendment or corrigendum.
      #
      #   EN 285:2015+A1:2021              consolidated(base, A1)
      #   EN 71-1:2011/A1/A2/A3:2021       A3(A2(A1(base)))
      #   EN 13480-2:2017+A1+A2+A7:2020/A8:2021
      #                                    A8(consolidated(base, A1, A2, A7))
      #
      # The last shape is printed by CEN and sold by EVS ("+A1+A2+A3+A7:2020/
      # A8:2021"); reading only the first item, as this builder used to,
      # silently dropped the rest of the designation.
      def build_supplement_run(base, run)
        bundle = nil
        document = base

        run.each do |item|
          if item[:separator] == "+"
            bundle ||= Identifiers::ConsolidatedIdentifier.new(identifiers: [document])
            bundle.identifiers += [supplement_identifier(item)]
            document = bundle
          else
            document = supplement_identifier(item, base: document)
            bundle = nil
          end
        end

        document
      end

      # The amendment/corrigendum of one run item, standalone (with its
      # +base+) or as a member of a consolidated identifier (the bundle holds
      # the base document once, so a member carries none).
      def supplement_identifier(item, base: nil)
        attrs = { number: item[:number], year: item[:year] }
        attrs[:month] = item[:month] if item[:month]
        attrs[:base] = base if base

        klass = item[:type] == :amendment ? Identifiers::Amendment : Identifiers::Corrigendum
        klass.new(**attrs)
      end

      # A number or month the grammar captured as an empty string is stored
      # as nil: `to_hash` drops an empty string, so from_hash would give nil
      # and the two identifiers would not be `==`.
      def present_string(value)
        str = value&.to_s
        str unless str.nil? || str.empty?
      end

      def build_fragment_identifier(data)
        # Build base identifier first (without amendment/fragment)
        base_data = data.dup
        base_data.delete(:amendment_number)
        base_data.delete(:fragment_number)

        base = locate_identifier_klass(base_data).new
        assign_attributes(base, base_data)

        # Build Amendment identifier wrapping the base. The compact
        # fragment spelling can carry the amendment's own year
        # (EN 60038/A1:2009 FRAG2); the AMD-keyword spelling cannot.
        amendment = Identifiers::Amendment.new(
          base: base,
          number: data[:amendment_number].to_s,
          year: data[:amendment_year]&.to_s,
        )

        # Build Fragment wrapping the amendment
        Identifiers::Fragment.new(
          base: amendment,
          number: data[:fragment_number].to_s,
        )
      end

      def locate_identifier_klass(parsed_hash)
        # Special case: Use adopted_european_norm for adopted identifiers
        return Identifiers::AdoptedEuropeanNorm if parsed_hash[:adopted_string]

        # Check if publisher is actually a type code (CWA, HD, ES, CR, ENV act as publisher)
        publisher_str = parsed_hash[:publisher].to_s
        if CenCenelec::PUBLISHER_TYPES.include?(publisher_str)
          typed_stage = CenCenelec.locate_stage(publisher_str)
          if (klass = CenCenelec.locate_type(typed_stage.type_code))
            return klass
          end
        end

        # Use type or stage to determine class via the module's registry
        type_or_stage = parsed_hash[:type_with_stage] || parsed_hash[:type] || parsed_hash[:stage] || ""
        typed_stage = CenCenelec.locate_stage(type_or_stage) || CenCenelec.default_typed_stage
        CenCenelec.locate_type(typed_stage.type_code) || Identifiers::EuropeanNorm
      end

      def cast(type, value)
        case type
        when :type_with_stage
          # Lookup from register
          typed_stage = CenCenelec.locate_stage(value.to_s) || CenCenelec.default_typed_stage
          {
            stage: typed_stage.to_stage,
            type: typed_stage.to_type,
            typed_stage: typed_stage,
          }

        when :publisher
          Components::Publisher.new(body: value.to_s)

        when :copublisher
          # Map singular :copublisher to :copublishers array
          { copublishers: [Components::Publisher.new(body: value.to_s)] }

        when :copublishers
          # Handle array of copublishers
          Array(value).map do |v|
            Components::Publisher.new(body: v[:copublisher].to_s)
          end

        when :number
          value.to_s

        when :parts
          # The dash face captures a multi-level part whole ("5-1-1"); the
          # dotted face of the harmonization documents repeats the rule
          # ("HD 384.7.711 S1:2003" is three parts). Join them with the
          # separators they print with, so the part is the whole column and
          # no level is dropped; the first one's separator is the facet the
          # renderer prints before it.
          parts_array = Array(value)
          if parts_array.any?
            part_str = parts_array.each_with_index.map do |part, index|
              index.zero? ? part[:part].to_s : "#{part[:part_separator]}#{part[:part]}"
            end.join

            attrs = { part: part_str }
            separator = parts_array.first[:part_separator].to_s
            attrs[:part_separator] = separator unless separator.empty?
            attrs
          end

        when :part
          value[:part].to_s if value.is_a?(Hash)

        when :version
          value.to_s unless value.to_s.empty?

        when :year, :date
          # Check if month is present in the data and include it
          month_val = @data[:month]&.to_s
          date_attrs = { year: value.to_s }
          date_attrs[:month] = month_val if month_val && !month_val.empty?
          { date: Components::Date.new(**date_attrs) }

        when :month
          # Month is handled together with year, so skip it here
          nil

        when :type
          Components::Type.new(abbr: value.to_s)

        when :stage
          # Lookup stage in TYPED_STAGES register
          typed_stage = CenCenelec.locate_stage(value.to_s) || CenCenelec.default_typed_stage
          {
            stage: typed_stage.to_stage,
            typed_stage: typed_stage,
          }

        when :edition
          # The single-identifier branch inherits the shared
          # Components::Edition-typed edition ("EN 196-3:2005 ED2",
          # "EN 300 092-5 ed.1.2.4:2005"); a bare string raised on to_hash.
          Pubid::Components::Edition.new(number: value.to_s)

        when :adopted_string
          # Don't cast here, handled in build_adopted_identifier
          nil

        when :supplements
          # Handled separately by supplement_run
          nil

        when :bundle_numbers
          # The bound run arrives as [{bundle_number: "116206"}, …]; the
          # class holds the numbers themselves.
          Array(value).map do |v|
            v.is_a?(Hash) ? v[:bundle_number].to_s : v.to_s
          end

        else
          value
        end
      end

      def build_adopted_identifier(data)
        # Parse the adopted identifier string with appropriate flavor
        adopted_str = data[:adopted_string]&.to_s&.strip
        return nil unless adopted_str && !adopted_str.empty?

        adopted_id = if adopted_str.start_with?("ISO/IEC") || adopted_str.include?("ISO/IEC")
                       Pubid::Iso.parse(adopted_str)
                     elsif adopted_str.start_with?("ISO")
                       Pubid::Iso.parse(adopted_str)
                     elsif adopted_str.start_with?("IEC")
                       Pubid::Iec.parse(adopted_str)
                     elsif adopted_str.start_with?("CISPR")
                       # CISPR might need specific handling
                       nil
                     end

        # The publisher is a Components::Publisher (EN is the default for
        # adoptions); a second publisher ("CEN/CLC") is a copublisher.
        copublishers = if data[:copublishers]
                         Array(data[:copublishers]).map do |copub|
                           copub[:copublisher].to_s
                         end
                       elsif data[:copublisher]
                         [data[:copublisher].to_s]
                       else
                         []
                       end

        attrs = { adopted: adopted_id }
        # "prEN ISO 1234:2020": the draft stage is on the CEN adoption. The
        # parser captures it as type_with_stage and not as a publisher, and
        # it used to be dropped here, so the identifier rendered as "EN ISO".
        if data[:type_with_stage]
          attrs.merge!(cast(:type_with_stage, data[:type_with_stage]))
        end
        # The ETSI version tail of an adoption ("EN ISO 10993-4 V2:2017"):
        # the adopted string stops before the V witness (grammar, wave 2),
        # so version and its date land on the adoption wrapper. The date
        # binds only beside a version: without one the top-level `year`
        # belongs to the supplement ("…:2016/AC:2016"), never the base.
        if data[:version]
          attrs[:version] = data[:version].to_s
          if data[:year]
            attrs[:date] = Components::Date.new(year: data[:year].to_s)
          end
        end
        if data[:edition]
          attrs[:edition] =
            Pubid::Components::Edition.new(number: data[:edition].to_s)
        end
        if data[:publisher]
          attrs[:publisher] =
            Components::Publisher.new(body: data[:publisher].to_s)
        end
        # Only when present: an empty collection would not survive to_hash,
        # and from_hash would then give nil where the parse gave [].
        unless copublishers.empty?
          attrs[:copublishers] = copublishers.map do |body|
            Components::Publisher.new(body: body)
          end
        end

        Identifiers::AdoptedEuropeanNorm.new(**attrs)
      end

      # Implicit adoption by number range. Returns an AdoptedEuropeanNorm
      # wrapping the IEC identifier that the EN number implies, or nil if the
      # number does not fall in the IEC range. Limited to IEC range only —
      # see the call site comment for why the ISO range is excluded.
      def build_implicit_adoption(data)
        num_str = data[:number].to_s.strip
        return nil unless num_str.match?(/\A\d{1,6}\z/)
        return nil unless (60_000..79_999).cover?(num_str.to_i)

        # The publisher is the "EN" default.
        Identifiers::AdoptedEuropeanNorm.new(
          implicit_adoption: true,
          adopted: Pubid::Iec.parse(
            implicit_iec_reference(num_str, data[:year]),
          ),
        )
      end

      def implicit_iec_reference(number, year)
        year = year.to_s.strip
        year.empty? ? "IEC #{number}" : "IEC #{number}:#{year}"
      end

      def build_env_adopted_identifier(data)
        # Parse the adopted identifier string
        adopted_str = data[:adopted_string]&.to_s&.strip
        return nil unless adopted_str && !adopted_str.empty?

        adopted_id = if adopted_str.start_with?("ISO/IEC") || adopted_str.include?("ISO/IEC")
                       Pubid::Iso.parse(adopted_str)
                     elsif adopted_str.start_with?("ISO")
                       Pubid::Iso.parse(adopted_str)
                     elsif adopted_str.start_with?("IEC")
                       Pubid::Iec.parse(adopted_str)
                     end

        # The publisher is ENV, as for a plain "ENV 1613:1995"; the
        # SingleIdentifier default is EN.
        Identifiers::EuropeanPrestandard.new(
          publisher: Components::Publisher.new(body: "ENV"),
          adopted: adopted_id,
        )
      end

    end
  end
end

Pubid::CenCenelec::Builder.prepend(Pubid::Builder::AllPartsWrap)
