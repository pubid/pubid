# frozen_string_literal: true

module Pubid
  module Bsh
    class Builder
      def self.build(parsed_data)
        new.build(parsed_data)
      end

      def build(data)
        Identifiers::Publication.new(number: data[:number].to_s)
      end
    end
  end
end

Pubid::Bsh::Builder.prepend(Pubid::Builder::AllPartsWrap)
