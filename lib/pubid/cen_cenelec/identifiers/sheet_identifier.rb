# frozen_string_literal: true

module Pubid
  module CenCenelec
    module Identifiers
      # The EN adoption of an IEC SHEET: "EN 60695-2-1/0:2001" (section 1,
      # sheet 0 — the IEC flavor's sheet_number wire key under its own
      # name). Renders "/N" after the part chain.
      class SheetIdentifier < SingleIdentifier
        attribute :sheet_number, :string
      end
    end
  end
end
