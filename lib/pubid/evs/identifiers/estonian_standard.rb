# frozen_string_literal: true

module Pubid
  module Evs
    module Identifiers
      # A plain Estonian standard: "EVS 921:2019", optionally carrying the
      # TS/TR type ("EVS-TS 1:2019") and the CEN spine's part chain spelling
      # ("EVS 1991-4:2003", "EVS 1992-1-1:2003" — the home-grown series
      # published in parts, read into the `part` slot the shared base
      # declares).
      class EstonianStandard < ::Pubid::Evs::Identifier
        attribute :number, :string
        attribute :year, :string
        attribute :evs_type, :string
      end
    end
  end
end
