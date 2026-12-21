# frozen_string_literal: true

module Pubid
  module CenPfs
    # The adopted-base dispatch hook (pubid-grammar#121 feature 4, the §4
    # coded escape hatch). The generated builder calls this module at two
    # explicit points — the captured adopted run, and the implicit probe —
    # and this module owns the value-dependent dispatch the declaration
    # cannot carry:
    #
    #   * the adopted string parses with the owning scheme's flavor
    #     ("ISO/IEC" and "ISO" leads through Pubid::Iso, "IEC" through
    #     Pubid::Iec);
    #   * an ENV-prefixed adoption switches the class to the prestandard
    #     (the coded ENV branch), the publisher staying ENV;
    #   * an EN with a bare number in the IEC range (60000-79999) adopts
    #     the corresponding IEC standard implicitly — the ISO-only range
    #     is intentionally NOT mapped (too many real CEN publications
    #     would change type; pubid#249);
    #   * the wrapper's own glued edition face ("HD IEC 60364-8-81 ED1")
    #     lifts out of the run BEFORE the delegation — the owning flavor
    #     drops it, the wrapper column carries it (the coded builder's own
    #     extraction).
    module AdoptedBase
      IMPLICIT_IEC_RANGE = (60_000..79_999)

      class << self
        # The adoption identifier the captured run builds, or nil when the
        # run names no known flavor (the caller surfaces the parse error).
        def build(builder, data)
          adopted_str = builder.unwrap(data[:adopted])&.to_s&.strip
          return nil unless adopted_str && !adopted_str.empty?

          run, edition = extract_edition(builder, adopted_str)
          adopted_id = parse_adopted(run)
          publisher = builder.unwrap(data[:publisher])&.to_s
          return env_adopted(adopted_id) if publisher == "ENV"

          attrs = adoption_attrs(builder, data, adopted_id, publisher)
          attrs[:edition] = edition_value(builder, edition) if edition
          Identifiers::AdoptedEuropeanNorm.new(**attrs)
        end

        # The implicit adoption probe: an EN with a bare IEC-range number,
        # no parts and no supplements, adopts the corresponding IEC
        # standard (the coded builder's own guard). nil otherwise. The
        # wrapper carries the printed-face facet (pubid#874).
        def implicit(builder, data)
          return nil unless implicit_adoption?(builder, data)

          number = builder.unwrap(data[:number])&.to_s&.strip
          return nil unless number&.match?(/\A\d{1,6}\z/)
          return nil unless IMPLICIT_IEC_RANGE.cover?(number.to_i)

          Identifiers::AdoptedEuropeanNorm.new(
            implicit_adoption: true,
            adopted: Pubid::Iec.parse(
              implicit_iec_reference(number, builder.unwrap(data[:year])),
            ),
          )
        end

        private

        def implicit_iec_reference(number, year)
          year = year.to_s.strip
          year.empty? ? "IEC #{number}" : "IEC #{number}:#{year}"
        end

        # The ENV adoption switch: the prestandard wraps the adopted
        # document, its publisher staying ENV.
        def env_adopted(adopted_id)
          Identifiers::EuropeanPrestandard.new(
            publisher: ::Pubid::Components::Publisher.new(body: "ENV"),
            adopted: adopted_id,
          )
        end

        # The adoption's own columns: the draft stage rides the CEN
        # adoption ("prEN ISO 1234:2020"), the publisher face, and the
        # copublishers.
        def adoption_attrs(builder, data, adopted_id, publisher)
          attrs = { adopted: adopted_id }
          attrs.merge!(stage_attrs(builder, data))
          attrs[:publisher] =
            ::Pubid::Components::Publisher.new(body: publisher) if publisher
          copubs = Array(data[:copublishers]).map do |row|
            value = builder.unwrap(row[:copublisher] || row["copublisher"])
            ::Pubid::Components::Publisher.new(body: value.to_s)
          end
          attrs[:copublishers] = copubs unless copubs.empty?
          attrs
        end

        def stage_attrs(builder, data)
          stage = builder.unwrap(data[:stage])
          return {} unless stage

          typed_stage = ::Pubid::CenPfs::Builder.stage_by_code(
            ::Pubid::CenPfs::Builder::STAGE_MAP.fetch(stage.to_s),
          )
          { typed_stage: typed_stage, type: typed_stage.to_type,
            stage: typed_stage.to_stage }
        end

        # The coded guard: the EN publisher alone, no copublishers, no
        # parts, no supplements — only then may the number imply adoption.
        def implicit_adoption?(builder, data)
          builder.unwrap(data[:publisher])&.to_s == "EN" &&
            Array(data[:copublishers]).none? &&
            builder.unwrap(data[:part]).nil? &&
            Array(data[:supplements]).none?
        end

        # The declared glued edition face, lifted from the run's tail
        # ("HD IEC 60364-8-81 ED1" — the ordinal glues to the face; the
        # coded grammar's adopted_string stops before the ED rule).
        # Returns the cleaned run and the ordinal; a run with no face
        # passes through untouched.
        def extract_edition(builder, adopted_str)
          unless builder.class.const_defined?(:ADOPTED_EDITION_FACE)
            return [adopted_str, nil]
          end

          face = builder.class::ADOPTED_EDITION_FACE
          match = adopted_str.match(/\s+#{face}(\d+)\s*\z/)
          return [adopted_str, nil] unless match

          [adopted_str.sub(/\s+#{face}#{match[1]}\s*\z/, ""), match[1]]
        end

        # The lifted edition ordinal on the wrapper's column: the declared
        # column kind ("edition" — the shared Components::Edition, the coded
        # CenCenelec shape; the default plain string is the coded-BSI shape).
        def edition_value(builder, edition)
          kind = if builder.class.const_defined?(:ADOPTED_EDITION_KIND)
                   builder.class::ADOPTED_EDITION_KIND
                 end
          return edition unless kind == "edition"

          ::Pubid::Components::Edition.new(number: edition.to_s)
        end

        # "EN ISO 13485:2016/Amd 1:2016" parses the ADOPTED string with the
        # ISO flavor (its amendment spelling included); an IEC lead token
        # parses with the IEC flavor. CISPR stays unparsed (the coded
        # builder's own boundary).
        def parse_adopted(adopted_str)
          if adopted_str.start_with?("IEC")
            Pubid::Iec.parse(adopted_str)
          elsif adopted_str.start_with?("ISO")
            Pubid::Iso.parse(adopted_str)
          end
        end
      end
    end
  end
end
