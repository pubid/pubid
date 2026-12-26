# frozen_string_literal: true

module Pubid
  module AsdStan
    module Identifiers
      # One of the S-Series of IPS (Integrated Product Support)
      # specifications — the code is the S marker, a four-character block
      # and the discipline letter:
      #
      # - S1000D, S1000D Issue 7, S1000D Issue 6.0
      # - S2000M 3.1 (a bare decimal issue)
      # - SX000i, SX001G (the SX guides of the same series)
      # - ASD-STAN S 1000D (the organization-prefixed spelling)
      class IpsSpecification < Pubid::AsdStan::Identifier
        def self.type
          { key: :ips, title: "IPS Specification", short: nil }
        end
      end
    end
  end
end
