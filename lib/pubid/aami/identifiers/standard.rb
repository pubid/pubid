# frozen_string_literal: true

module Pubid
  module Aami
    module Identifiers
      # AAMI standard / publication designation.
      #
      # Examples:
      # - AAMI TIR30:2011 (2016)
      # - AAMI/IEC TIR80001-2-7:2014
      # - AAMI HIT1000-4(PS):2020
      class Standard < Pubid::Aami::Identifier
        def self.type
          { key: :standard, title: "Standard", short: nil }
        end
      end
    end
  end
end
