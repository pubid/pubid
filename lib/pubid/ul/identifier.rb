# frozen_string_literal: true

module Pubid
  module Ul
    # Base class for every UL identifier AND the flavor's parse entry point.
    # The concrete type (Identifiers::Standard) descends from it, so a
    # parsed UL id is an instance of Pubid::Ul::Identifier.
    class Identifier < ::Pubid::Identifier
      # UL's standard number, with the letter suffix and the dash-joined
      # parts the catalogue prints ("62368-1", "746C", "486A-486B"). One
      # attribute: the parts are the designation, and each is its own
      # document.
      attribute :number, :string

      # The edition year, after a colon (or a dash in the catalogues that
      # set it off that way). A plain string, as AMCA and ASHRAE model their
      # years.
      attribute :year, :string

      # The publisher is always UL.
      attribute :publisher, Components::Publisher, default: -> {
        Components::Publisher.new(body: "UL")
      }

      # Parse a UL identifier string into an identifier object
      # @param identifier [String] the UL identifier string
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

        parsed = Pubid::Parg::Model.bound(:ul, identifier)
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

      # The document type in the MR/slug: "standard".
      def mr_type
        self.class.respond_to?(:type) ? self.class.type[:key]&.to_s : nil
      end

      # "ul": the publisher is the only one.
      def mr_publisher
        publisher.to_s.downcase
      end
    end
  end
end
