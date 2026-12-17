# frozen_string_literal: true

module Pubid
  module Nema
    # Builds a NEMA identifier from the parsanol bound tree.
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
        when :copublishers
          Array(value).map do |entry|
            body = entry.is_a?(Hash) ? entry[:copublisher] : entry
            Components::Publisher.new(body: body.to_s)
          end
        when :series, :series_separator, :number, :date_separator, :year,
             :standard_keyword, :affirmation_kind, :affirmation_year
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

Pubid::Nema::Builder.prepend(Pubid::Builder::AllPartsWrap)
