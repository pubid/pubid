# frozen_string_literal: true

module Pubid
  module CenCenelec
    module Identifiers
      # The EN designating a RANGE of sheets of a part: "EN 60684-3-100
      # kuni 105:2002" — the Estonian "kuni" is "to" (the English spelling
      # is attested too: "EN 60684-3-340 to 342:2004"). The range end and
      # the printed separator are their own attributes so the face renders
      # as printed; the base attrs (number, part, year) inherit from the
      # single-identifier root.
      class SheetRange < SingleIdentifier
        attribute :range_sep, :string
        attribute :range_end, :string
      end
    end
  end
end
