# frozen_string_literal: true

module Pubid
  module Ul
    module Identifiers
      # UL standard designation.
      #
      # Examples:
      # - UL 62368-1
      # - UL 62368-1:2020
      # - UL 486A-486B
      class Standard < Pubid::Ul::Identifier
        def self.type
          { key: :standard, title: "Standard", short: nil }
        end
      end
    end
  end
end
