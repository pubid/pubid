# frozen_string_literal: true

module Pubid
  module Aia
    module Identifiers
      # A military standard administered under the NAS program, printed with
      # the MS series token:
      #
      # - MS 24665
      # - MS 24665RevA
      class MilitaryStandard < Pubid::Aia::Identifier
        def self.type
          { key: :ms, title: "Military Standard", short: "MS" }
        end
      end
    end
  end
end
