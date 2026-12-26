# frozen_string_literal: true

module Pubid
  module Ul
    # Builds a UL identifier from the parsanol bound tree.
    class Builder < Pubid::Builder::Base
      def self.build(parsed_data)
        new.build(parsed_data)
      end

      private

      def default_identifier_class
        Identifiers::Standard
      end

      def cast(type, value)
        case type
        when :publisher
          Components::Publisher.new(body: value.to_s)
        when :number, :year
          value.to_s
        when :all_parts
          nil
        else
          raise ArgumentError, "Unknown parameter type: #{type}"
        end
      end
    end
  end
end

Pubid::Ul::Builder.prepend(Pubid::Builder::AllPartsWrap)
