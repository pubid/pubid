# frozen_string_literal: true

module Pubid
  module AsdStan
    module Identifiers
      # A proposed European standard in the ASD-STAN programme, printed with
      # the prEN stage and (in the catalogue) a provisional edition:
      #
      # - ASD-STAN prEN 9100:2018
      # - ASD-STAN prEN 4650 P3
      # - ASD-STAN prEN 3545-004 P4
      # - ASD-STAN prEN 6128 P3 - Corrigendum
      # - ASD-STAN prEN 3014 P4-Corrigendum 1
      class ProposedEuropeanStandard < Pubid::AsdStan::Identifier
        def self.type
          { key: :pren, title: "Proposed European Standard", short: "prEN" }
        end
      end
    end
  end
end
