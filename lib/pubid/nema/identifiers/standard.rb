# frozen_string_literal: true

module Pubid
  module Nema
    module Identifiers
      # NEMA standard / publication designation.
      #
      # Examples:
      # - NEMA MG 10070-2026
      # - ANSI NEMA MW 01000-2025
      # - ANSI/NEMA C78.377-2017 (R2024)
      # - ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020)
      class Standard < Pubid::Nema::Identifier
        def self.type
          { key: :standard, title: "Standard", short: nil }
        end
      end
    end
  end
end
