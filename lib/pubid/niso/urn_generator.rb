# frozen_string_literal: true

module Pubid
  module Niso
    # Emits `urn:niso:rp:<number>:<year>` in the print order the identifier
    # carries (the 2005-2006 series' year first), so the URN round-trips
    # back to the printed identifier.
    class UrnGenerator < Pubid::UrnGenerator::Base
      def generate
        year = identifier.date&.year.to_s
        number = identifier.number.to_s
        segments = (identifier.year_first ? [year, number] : [number, year]).reject(&:empty?)
        ["urn", "niso", type_key(identifier), *segments].join(":")
      end

      private

      def type_key(id)
        case id
        when Identifiers::Tr then "tr"
        else "rp"
        end
      end
    end
  end
end
