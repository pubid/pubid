# frozen_string_literal: true

module Pubid
  module Niso
    # Base class for every NISO identifier AND the flavor's parse/create
    # entry point — mirrors Pubid::Xsf::Identifier. The concrete types
    # (Identifiers::Rp, Identifiers::Tr) descend from this class, so a
    # parsed NISO id is an instance of Pubid::Niso::Identifier.
    class Identifier < ::Pubid::Identifier
      # The series number, kept as a string to preserve zero padding
      # ("02", not 2).
      attribute :number, :string

      # The edition year rides the base class's `date` (Components::Date).

      # The 2005-2006 series prints the year first ("NISO RP-2005-02");
      # the current series prints the number first ("NISO RP-30-2020").
      # Spelling only, so `==`, `hash` and `===` skip it.
      attribute :year_first, :boolean
      equality_ignored :year_first

      NISO_TYPE_MAP = {
        "pubid:niso:rp" => "Pubid::Niso::Identifiers::Rp",
        "pubid:niso:tr" => "Pubid::Niso::Identifiers::Tr",
      }.freeze

      key_value do
        map "_type", to: :_type, polymorphic_map: NISO_TYPE_MAP
        map "number", to: :number
        map "date", to: :date
        map "publisher", to: :publisher
        map "year_first", to: :year_first
      end

      # Publisher name. A plain constant (not a `publisher` method) so it
      # does not shadow the inherited lutaml `publisher` attribute.
      PUBLISHER = "NISO"

      def to_s(**opts)
        render(format: :human, **opts)
      end

      def publisher_prefixes
        []
      end

      # Parse a NISO identifier string into an identifier object
      # @param identifier [String] the NISO identifier string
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

        parsed = Pubid::Parg::Model.bound(:niso, identifier)
        Builder.build(parsed)
      end
    end
  end
end
