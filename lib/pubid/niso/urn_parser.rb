# frozen_string_literal: true

module Pubid
  module Niso
    # Parses NISO URNs back into identifiers.
    #
    # UrnGenerator emits `urn:niso:{rp|tr}:{a}:{b}` in print order. The
    # segments disambiguate: a four-digit 19xx/20xx run is the year, so
    # "urn:niso:rp:2005:02" reads year-first and "urn:niso:rp:30:2020"
    # reads number-first.
    class UrnParser < Pubid::UrnParser::Base
      YEAR = /\A(?:19|20)\d{2}\z/

      def parse_urn(urn)
        body = strip_namespace(urn)
        type, a, b = split_parts(body)
        return flavor_parse("NISO #{type.upcase}-#{a}") if b.nil?

        flavor_parse("NISO #{type.upcase}-#{a}-#{b}")
      end
    end
  end
end
