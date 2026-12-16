# frozen_string_literal: true

module Pubid
  module Bsh
    class Identifier < ::Pubid::Identifier
      attribute :publisher, :string, default: "BSH"
      attribute :number, :string

      BSH_TYPE_MAP = {
        "pubid:bsh:publication" => "Pubid::Bsh::Identifiers::Publication",
      }.freeze

      key_value do
        map "_type", to: :_type, polymorphic_map: BSH_TYPE_MAP
        map "number", to: :number
      end

      PUBLISHER = "BSH"

      def to_s(**opts)
        render(format: :human, **opts)
      end

      def self.parse(identifier)
        unless identifier.is_a?(String)
          raise Pubid::Errors::InvalidInputError,
                Pubid::INPUT_NOT_A_STRING_MESSAGE
        end

        if identifier.length > Pubid::MAX_INPUT_LENGTH
          raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
        end

        identifier = ::Pubid.utf8_input(identifier)

        parsed = Pubid::Parg::Model.bound(:bsh, identifier)
        Builder.build(parsed)
      end
    end
  end
end
