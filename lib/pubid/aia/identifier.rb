# frozen_string_literal: true

module Pubid
  module Aia
    # Base class for every AIA identifier AND the flavor's parse entry point.
    # The four concrete types (Identifiers::*) descend from it, so a parsed
    # AIA id is an instance of Pubid::Aia::Identifier.
    #
    # The faces:
    #   NAS 1149 / NAS488 / NASM 24665 / NAM 1113 / NA0132   part standards
    #   MS 24665 / MS 24665RevA                               military standards
    #   NAS 1149 Rev 3, NAS9300-003, NASM21143/2, NAS1121-NAS1128
    #   SGC-1, AIA R-017, AIA-07500-001, AIA/NAS 979
    class Identifier < ::Pubid::Identifier
      # The series token: "NAS" (National Aerospace Standard), "NASM"/"NAM"
      # (the converted MIL-specs, inch/metric), "NA" (the metric prefix),
      # "MS" (the military standards the NAS program administers), the "AIA"
      # and "SGC" tokens of the association's own publications. Identity —
      # "NAS 1149", "NASM 1149" and "MS 24665" are three different documents.
      attribute :series, :string

      # How the series joins its number: glued ("NAS488", the catalogue's and
      # the mailing's own printing) or a space ("NAS 1149", the issue's).
      # Spelling only.
      attribute :series_separator, :string, default: -> { "" }
      equality_ignored :series_separator

      # The designator number: "1149", "0132" (the zero-padded metric
      # numbers), "24665".
      attribute :number, :string

      # The configuration inside a part standard ("NAS9300-003",
      # "NASM1312-1"): the number after the dash. Identity.
      attribute :dash_number, :string

      # The slash style of a converted MIL-spec ("NASM21143/2"). Identity.
      attribute :style, :string

      # A range row of the mailing ("NAS1121-NAS1128"): the trailing
      # designator, kept verbatim with its repeated series token. Identity.
      attribute :range_end, :string

      # The revision — "3" of "NAS 1149 Rev 3", "A" of "MS 24665RevA".
      # Identity: a revision is a different edition of the record.
      attribute :revision, :string
      # The printed revision marker: " Rev " on the spaced face, "Rev" on the
      # glued one. Spelling only.
      attribute :revision_marker, :string, default: -> { " Rev " }
      equality_ignored :revision_marker

      # The report series letter of "AIA R-017". Identity.
      attribute :report_series, :string

      # The publisher is always the association.
      attribute :publisher, Components::Publisher, default: -> {
        Components::Publisher.new(body: "AIA")
      }

      # Parse an AIA identifier string into an identifier object
      # @param identifier [String] the AIA identifier string
      # @return [Identifier] the concrete identifier type
      # @raise [Pubid::Errors::InvalidInputError] when the input exceeds the
      #   maximum length
      # @raise [Pubid::Errors::ParseError] when parsing fails
      def self.parse(identifier)
        unless identifier.is_a?(String)
          raise Pubid::Errors::InvalidInputError,
                Pubid::INPUT_NOT_A_STRING_MESSAGE
        end

        if identifier.length > Pubid::MAX_INPUT_LENGTH
          raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
        end

        identifier = ::Pubid.utf8_input(identifier)

        parsed = Pubid::Parg::Model.bound(:aia, identifier)
        Builder.build(parsed)
      end

      def to_s(**opts)
        render(format: :human, **opts)
      end

      # The document type in the MR/slug: the type key.
      def mr_type
        self.class.respond_to?(:type) ? self.class.type[:key]&.to_s : nil
      end

      # The publisher group, as the printed face writes it and made
      # filename-safe: "aia" or "aia-nas".
      def mr_publisher
        group = Array(copublishers).map { |c| c.to_s.downcase.tr("/", "-") }
        group << publisher.to_s.downcase
        group.reject(&:empty?).join("-")
      end

      # Everything that names the record beyond the number: the series, the
      # dash number, the style, the range end, the revision and the report
      # series — so the part variants and revisions never share a slug.
      def mr_number_with_part
        segments = [series&.to_s&.downcase, number&.to_s]
        segments << dash_number if dash_number
        segments << "style#{style}" if style
        segments << "range#{range_end}" if range_end
        segments << "rev#{revision}" if revision
        segments << "report#{report_series}" if report_series
        joined = segments.compact.reject(&:empty?).join("-")
        joined.empty? ? nil : joined.downcase
      end
    end
  end
end
