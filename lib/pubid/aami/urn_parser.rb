# frozen_string_literal: true

module Pubid
  module Aami
    # Parses AAMI URNs back into identifiers.
    #
    # UrnGenerator emits:
    #   urn:aami:<number>[:<year>][:series.<series>][:reaff.<year>][:ps.<mark>]
    #             [:copub.<cp1>-<cp2>][:<type>]
    #
    # The parser rebuilds the printed designation from the segments and
    # delegates to the flavor's text parser, so the identifier comes back
    # as the same class.
    class UrnParser < Pubid::UrnParser::Base
      YEAR = /\A(?:19|20)\d{2}\z/

      def parse_urn(urn)
        number, *rest = split_parts(strip_namespace(urn))
        year = rest.first&.match?(YEAR) ? rest.shift : nil
        keyed = rest.grep(/\./).to_h { |token| token.split(".", 2) }
        flavor_parse(printed(number, year, keyed))
      end

      private

      def printed(number, year, keyed)
        text = +copublisher_group(keyed["copub"])
        text << " "
        text << "#{keyed['series']} " if keyed["series"]
        text << number.to_s
        text << keyed["ps"].to_s if keyed["ps"]
        text << ":#{year}" if year
        text << " (#{keyed['reaff']})" if keyed["reaff"]
        text
      end

      # "AAMI" or AAMI with its slash-joined partners.
      def copublisher_group(copub)
        return "AAMI" unless copub

        [copub.split("-").map(&:upcase), "AAMI"].flatten.reverse.join("/")
      end
    end
  end
end
