# frozen_string_literal: true

module Pubid
  module AsdStan
    module Identifiers
      # The EN face of the ASD-STAN programme — the family transferred to
      # CEN, which is why a bare "EN 9100:2018" stays with the cen_cenelec
      # flavor and both spellings coexist:
      #
      # - ASD-STAN EN 9110:2017
      # - ASD-STAN EN 9120
      class EuropeanStandard < Pubid::AsdStan::Identifier
        def self.type
          { key: :en, title: "European Standard", short: "EN" }
        end
      end
    end
  end
end
