# frozen_string_literal: true

module Pubid
  module Aia
    # Parses AIA URNs back into identifiers.
    #
    # UrnGenerator emits:
    #   urn:aia:<type>:<number>[:series.<S>][:dash.<d>][:style.<s>]
    #            [:range.<r>][:rev.<v>][:rseries.<R>][:copub.<C>]
    #
    # The parser rebuilds the printed designation from the segments and
    # delegates to the flavor's text parser, so the identifier comes back
    # as the same class.
    class UrnParser < Pubid::UrnParser::Base
      def parse_urn(urn)
        type_key, number, *rest = split_parts(strip_namespace(urn))
        keyed = rest.to_h { |token| token.split(".", 2) }
        flavor_parse(printed(type_key, number, keyed))
      end

      private

      def printed(type_key, number, keyed)
        case type_key
        when "report" then "AIA #{keyed['rseries']}-#{number}"
        when "spec" then specification(number, keyed)
        when "part", "ms" then standard(number, keyed)
        else
          raise Pubid::Errors::UrnParseError,
                "unknown AIA identifier type: #{type_key.inspect}"
        end
      end

      # "AIA-07500-001" / "SGC-1".
      def specification(number, keyed)
        text = +"#{keyed['series']}-#{number}"
        text << "-#{keyed['dash']}" if keyed["dash"]
        text
      end

      # "NAS 1149", "NAS 1149 Rev 3", "NAS9300-003" → the spaced canonical
      # face ("NAS 9300-003"), which the grammar accepts.
      def standard(number, keyed)
        text = +""
        text << "#{keyed['copub'].split('-').join('/')}/" if keyed["copub"]
        text << "#{keyed['series']} #{number}"
        text << "-#{keyed['dash']}" if keyed["dash"]
        text << "/#{keyed['style']}" if keyed["style"]
        text << "-#{keyed['range']}" if keyed["range"]
        text << " Rev #{keyed['rev']}" if keyed["rev"]
        text
      end
    end
  end
end
