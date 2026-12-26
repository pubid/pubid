# frozen_string_literal: true

module Pubid
  module AsdStan
    module Identifiers
      # An ASD-STAN technical report, printed with a provisional edition:
      #
      # - ASD-STAN TR 9255 P2
      # - ASD-STAN TR 6058 P15
      class TechnicalReport < Pubid::AsdStan::Identifier
        def self.type
          { key: :tr, title: "Technical Report", short: "TR" }
        end
      end
    end
  end
end
