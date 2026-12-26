# frozen_string_literal: true

module Pubid
  module Aia
    module Identifiers
      # An AIA specification: the association's numbered documents and the
      # NAS development procedures (SGC-1), which rides the same printed
      # face — series token, dash, number, dash, part.
      #
      # - AIA-07500-001
      # - SGC-1
      class Specification < Pubid::Aia::Identifier
        def self.type
          { key: :spec, title: "AIA Specification", short: "AIA" }
        end
      end
    end
  end
end
