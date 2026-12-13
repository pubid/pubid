# frozen_string_literal: true

module Pubid
  module Niso
    # Builds an identifier object from the parsanol bound tree: the type
    # capture picks the concrete class (RP -> Identifiers::Rp,
    # TR -> Identifiers::Tr); the year_first capture carries the 2005-2006
    # series' print order.
    class Builder < Pubid::Builder::Base
      def self.build(parsed_data)
        new.build(parsed_data)
      end

      private

      def select_class(data)
        case data[:type].to_s.downcase
        when "tr" then Identifiers::Tr
        else Identifiers::Rp
        end
      end

      def cast(type, value)
        case type
        # The publisher is the flavor's PUBLISHER constant; the type capture
        # selected the concrete class. Neither lands on the identifier.
        when :publisher, :type
          nil
        when :number
          value.to_s
        when :year
          { date: Components::Date.new(year: value.to_s) }
        when :year_first
          { date: Components::Date.new(year: value.to_s), year_first: true }
        when :all_parts
          nil
        else
          raise ArgumentError, "Unknown parameter type: #{type}"
        end
      end
    end
  end
end

Pubid::Niso::Builder.prepend(Pubid::Builder::AllPartsWrap)
