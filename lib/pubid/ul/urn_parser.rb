# frozen_string_literal: true

module Pubid
  module Ul
    # Parses UL URNs back into identifiers.
    #
    # UrnGenerator emits:
    #   urn:ul:<number>[:<year>][:<type>]
    #
    # The parser rebuilds the printed designation from the segments and
    # delegates to the flavor's text parser, so the identifier comes back
    # as the same class.
    class UrnParser < Pubid::UrnParser::Base
      YEAR = /\A(?:19|20)\d{2}\z/

      def parse_urn(urn)
        number, *rest = split_parts(strip_namespace(urn))
        year = rest.first&.match?(YEAR) ? rest.shift : nil
        flavor_parse(printed(number, year))
      end

      private

      def printed(number, year)
        text = +"UL #{number}"
        text << ":#{year}" if year
        text
      end
    end
  end
end
