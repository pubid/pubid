# frozen_string_literal: true

module Pubid
  module AsdStan
    # Parses ASD-STAN URNs back into identifiers.
    #
    # UrnGenerator emits:
    #   urn:asd-stan:<type>:<number>[:<year>][:p.<pedition>][:cor[.<n>]]
    #                [:letter.<L>][:issue.<i>][:supp.<s>]
    #
    # The parser rebuilds the printed designation from the segments and
    # delegates to the flavor's text parser, so the identifier comes back
    # as the same class.
    class UrnParser < Pubid::UrnParser::Base
      YEAR = /\A\d{4}\z/

      def parse_urn(urn)
        type_key, number, *rest = split_parts(strip_namespace(urn))
        year = rest.first&.match?(YEAR) ? rest.shift : nil
        keyed = keyed_tokens(rest)
        flavor_parse(printed(type_key, number, year, keyed))
      end

      private

      # The plain-URN namespace is "asd-stan", not the module name's
      # squashed "asdstan".
      def flavor_name
        "asd-stan"
      end

      # "letter.d" → ["letter", "d"]; a bare "cor" is the unnumbered
      # corrigendum marker.
      def keyed_tokens(tokens)
        tokens.each_with_object({}) do |token, keyed|
          if token == "cor"
            keyed["cor"] = ""
          else
            key, value = token.split(".", 2)
            keyed[key] = value
          end
        end
      end

      def printed(type_key, number, year, keyed)
        text = +designation(type_key, number, keyed)
        text << ":#{year}" if year
        text << " P#{keyed['p']}" if keyed["p"]
        text << corrigendum(keyed) if keyed.key?("cor")
        text << " Issue #{keyed['issue']}" if keyed["issue"]
        text
      end

      # The type prefix of the printed face.
      def designation(type_key, number, keyed)
        case type_key
        when "pren" then "ASD-STAN prEN #{number}"
        when "en" then "ASD-STAN EN #{number}"
        when "tr" then "ASD-STAN TR #{number}"
        when "ips" then "S#{number}#{keyed['letter']}"
        when "ste" then "ASD-STE#{number}"
        when "sms" then "SM-#{number}#{keyed['supp'] ? ".#{keyed['supp']}" : ''}"
        else
          raise Pubid::Errors::UrnParseError,
                "unknown ASD-STAN identifier type: #{type_key.inspect}"
        end
      end

      # " - Corrigendum" or "-Corrigendum 1".
      def corrigendum(keyed)
        number = keyed["cor"].to_s
        " - Corrigendum#{number.empty? ? '' : " #{number}"}"
      end
    end
  end
end
