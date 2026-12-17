# frozen_string_literal: true

module Pubid
  module Nema
    # Base class for every NEMA identifier AND the flavor's parse entry
    # point. The concrete type (Identifiers::Standard) descends from it, so
    # a parsed NEMA id is an instance of Pubid::Nema::Identifier.
    class Identifier < ::Pubid::Identifier
      # The NEMA series token: "MG" (Motors and Generators), "MW" (Magnet
      # Wire) or the dotted ANSI series "C78". Absent on a bare designation
      # ("NEMA 250-2014").
      attribute :series, :string

      # How the series joins the number: the space of "MG 10070" or the dot
      # of "C78.377". Spelling only.
      attribute :series_separator, :string, default: -> { " " }
      equality_ignored :series_separator

      # The edition year rides a plain string attribute (as AMCA and ASHRAE
      # model their years), joined by "-" or ":". The separator is spelling
      # only.
      attribute :year, :string
      attribute :date_separator, :string, default: -> { "-" }
      equality_ignored :date_separator

      # The "Standard" word some NEMA designations carry ("ANSI/ASHRAE/NEMA
      # Standard 201-2016 (RA2020)"). Spelling only.
      attribute :standard_keyword, :string
      equality_ignored :standard_keyword

      # The trailing reaffirmation/supersession mark (" (R2024)",
      # " (RA2020)", " (S2014)"). The mark names a different edition of the
      # record, so it is identity — the same attribute names ANSI uses.
      attribute :affirmation_kind, :string
      attribute :affirmation_year, :string

      # The publisher is always NEMA; a leading co-publisher chain ("ANSI",
      # "ANSI/ASHRAE") rides the inherited `copublishers` collection.
      attribute :publisher, Components::Publisher, default: -> {
        Components::Publisher.new(body: "NEMA")
      }

      def self.reaffirmation_attributes
        %i[affirmation_year]
      end

      # Parse a NEMA identifier string into an identifier object
      # @param identifier [String] the NEMA identifier string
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

        parsed = Pubid::Parg::Model.bound(:nema, identifier)
        Builder.build(parsed)
      end

      def to_s(**opts)
        render(format: :human, **opts)
      end

      # The edition year is a plain string, not the inherited Components::Date,
      # so the default mr_year hook (which reads date) found nothing.
      def mr_year
        year&.to_s
      end

      # The document type in the MR/slug: "standard".
      def mr_type
        self.class.respond_to?(:type) ? self.class.type[:key]&.to_s : nil
      end

      # The publisher group, joined as the printed face writes it and made
      # filename-safe: "nema" or "ansi-nema".
      def mr_publisher
        group = Array(copublishers).map { |c| c.to_s.downcase.tr("/", "-") }
        group << publisher.to_s.downcase
        group.reject(&:empty?).join("-")
      end

      # The series and the affirmation mark are identity and must reach the
      # slug: "mg-10070" against "mw-10070", and "-r2024" against the plain
      # edition.
      def mr_number_with_part
        segments = [series&.to_s&.downcase, number&.to_s].compact
        joined = segments.join("-")
        joined += "-#{affirmation_kind.to_s.downcase}#{affirmation_year}" if
          affirmation_kind && affirmation_year
        joined.empty? ? nil : joined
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
