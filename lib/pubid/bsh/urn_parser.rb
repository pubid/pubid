# frozen_string_literal: true

module Pubid
  module Bsh
    class UrnParser < Pubid::UrnParser::Base
      def parse_urn(urn)
        body = strip_namespace(urn)
        _type, number = split_parts(body)
        flavor_parse("BSH #{number}")
      end
    end
  end
end
