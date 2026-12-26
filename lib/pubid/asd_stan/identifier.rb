# frozen_string_literal: true

module Pubid
  module AsdStan
    # Base class for every ASD-STAN identifier AND the flavor's parse entry
    # point. The six concrete types (Identifiers::*) descend from it, so a
    # parsed ASD-STAN id is an instance of Pubid::AsdStan::Identifier.
    #
    # The faces:
    #   ASD-STAN prEN 9100:2018                     proposed European standard
    #   ASD-STAN prEN 4650 P3                       … with a provisional edition
    #   ASD-STAN prEN 3014 P4-Corrigendum 1         … with a corrigendum
    #   ASD-STAN EN 9110:2017                       the published EN face
    #   ASD-STAN TR 9255 P2                         technical report
    #   S1000D / S1000D Issue 6.0 / S2000M 3.1      the S-Series IPS specifications
    #   ASD-STE100 Issue 8 / ASD-STE100-Issue 8     Simplified Technical English
    #   SM-0001 Issue C / SM-0001.01                the SMS series
    class Identifier < ::Pubid::Identifier
      # The designator number, keeping its printed dash part ("3545-004",
      # "2002-002"). For an S-Series specification it is the four-character
      # block the discipline letter completes ("1000" of "S1000D", "X000" of
      # "SX000i"); for the SMS series the zero-padded standard number
      # ("0001").
      attribute :number, :string

      # The edition year of the EN family, printed after a separator
      # ("ASD-STAN EN 9110:2017"). A plain string, as NEMA/AMCA/ASHRAE model
      # their years.
      attribute :year, :string
      attribute :date_separator, :string, default: -> { ":" }
      equality_ignored :date_separator

      # The provisional edition of a prEN/TR: "3" of "ASD-STAN prEN 4650 P3".
      # The "P" is the marker the type prints, never part of the value.
      attribute :provisional_edition, :string

      # A corrigendum prints both " - Corrigendum" and glued "-Corrigendum 1":
      # the marker is the fact, the number is the corrigendum's identity and
      # the join is spelling.
      attribute :corrigendum, :string
      attribute :corrigendum_number, :string
      attribute :corrigendum_separator, :string, default: -> { " - " }
      equality_ignored :corrigendum_separator

      # The discipline letter that completes an S-Series code: "D" of
      # S1000D, "M" of S2000M, "i" of SX000i. Identity — "S1000D" and a
      # hypothetical "S1000E" are different specifications.
      attribute :spec_letter, :string

      # The organization prefix on the S-Series face ("ASD-STAN S 1000D").
      # Absent on the bare designation, which is how the series is normally
      # cited, so it is spelling: one document either way.
      attribute :publisher_prefix, :string
      equality_ignored :publisher_prefix

      # The space of the "ASD-STAN S 1000D" spelling, between the S marker
      # and the code block. Spelling only.
      attribute :code_separator, :string, default: -> { "" }
      equality_ignored :code_separator

      # The issue of an S-Series specification ("7", "6.0", "3.1"), of the
      # STE specification ("8") or of an SMS standard ("C", the issue
      # letter). Identity: another issue is another edition of the record.
      attribute :issue, :string
      # The "Issue" word, printed on the S-Series/STE/SMS faces and absent
      # from a bare decimal issue ("S2000M 3.1").
      attribute :issue_marker, :string
      equality_ignored :issue_marker
      # The separator before the issue: the space of "S1000D Issue 7" and
      # the dash of the shop's glued "ASD-STE100-Issue 8".
      attribute :issue_separator, :string, default: -> { " " }
      equality_ignored :issue_separator

      # The dotted supplement number of the SMS series ("01" of
      # "SM-0001.01", the acceptance supplement).
      attribute :supplement, :string

      # The publisher is always the organization; the concrete types that
      # print no organization token (STE, SMS) override the default.
      attribute :publisher, Components::Publisher, default: -> {
        Components::Publisher.new(body: "ASD-STAN")
      }

      # Parse an ASD-STAN identifier string into an identifier object
      # @param identifier [String] the ASD-STAN identifier string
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

        parsed = Pubid::Parg::Model.bound(:asd_stan, identifier)
        Builder.build(parsed)
      end

      def to_s(**opts)
        render(format: :human, **opts)
      end

      # The edition year is a plain string, not the inherited
      # Components::Date, so the default mr_year hook (which reads date)
      # found nothing.
      def mr_year
        year&.to_s
      end

      # The document type in the MR/slug: the type key.
      def mr_type
        self.class.respond_to?(:type) ? self.class.type[:key]&.to_s : nil
      end

      # The organization token, filename-safe ("asd-stan").
      def mr_publisher
        publisher&.to_s&.downcase&.tr("/", "-")
      end

      # Everything that names the record beyond the number: the provisional
      # edition, the corrigendum, the S-Series letter, the issue and the
      # supplement — so two issues of one specification never share a slug.
      def mr_number_with_part
        segments = [number&.to_s]
        segments << spec_letter&.to_s
        segments << "p#{provisional_edition}" if provisional_edition
        if corrigendum
          segments << (corrigendum_number ? "cor#{corrigendum_number}" : "cor")
        end
        segments << "issue-#{issue}" if issue
        segments << "supp-#{supplement}" if supplement
        joined = segments.compact.reject(&:empty?).join("-")
        joined.empty? ? nil : joined.downcase
      end

      def exclude(*args)
        result = super
        if args.include?(:year) || args.include?(:date)
          result.date_separator = nil
        end
        result
      end
    end
  end
end
