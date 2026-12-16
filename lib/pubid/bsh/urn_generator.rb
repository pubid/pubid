# frozen_string_literal: true

module Pubid
  module Bsh
    class UrnGenerator < Pubid::UrnGenerator::Base
      def generate
        ["urn", "bsh", "publication", identifier.number.to_s].join(":")
      end
    end
  end
end
