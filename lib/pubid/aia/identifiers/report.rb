# frozen_string_literal: true

module Pubid
  module Aia
    module Identifiers
      # An AIA report, printed with the association mark and the report
      # series letter:
      #
      # - AIA R-017
      class Report < Pubid::Aia::Identifier
        def self.type
          { key: :report, title: "AIA Report", short: "R" }
        end
      end
    end
  end
end
