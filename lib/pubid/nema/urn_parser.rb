# frozen_string_literal: true

module Pubid
  module Nema
    # Parses NEMA URNs back into identifiers.
    #
    # UrnGenerator emits:
    #   urn:nema:<number>:<year>[:series.<series>][:affirm.<kind><year>]
    #             [:copub.<cp1>-<cp2>][:stdword][:<type>]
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
        stdword = rest.include?("stdword")
        flavor_parse(printed(number, year, keyed, stdword))
      end

      private

      def printed(number, year, keyed, stdword)
        text = +copublisher_group(keyed["copub"])
        text << " "
        text << "Standard " if stdword
        text << designation(keyed["series"], number)
        text << "-#{year}" if year
        text << affirmation(keyed["affirm"])
        text
      end

      # "NEMA" or the slash-joined co-publisher chain ending in NEMA.
      def copublisher_group(copub)
        return "NEMA" unless copub

        "#{copub.split('-').map(&:upcase).join('/')}/NEMA"
      end

      # A dotted series ("C78") joins its number with a dot; a letters-only
      # series ("MG", "MW") with the space of the printed face.
      def designation(series, number)
        return number unless series

        separator = series.match?(/\d/) ? "." : " "
        "#{series.upcase}#{separator}#{number}"
      end

      # "affirm.RA2020" → " (RA2020)".
      def affirmation(token)
        return "" unless token

        match = token.match(/\A([A-Za-z]+)(\d+)\z/)
        return " (#{token})" unless match

        " (#{match[1]}#{match[2]})"
      end
    end
  end
end
