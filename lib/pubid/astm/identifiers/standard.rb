# frozen_string_literal: true

module Pubid
  module Astm
    module Identifiers
      class Standard < Base
        include CodeNumber

        attribute :sub_year, :string        # a, b, c
        attribute :reapproval, :string      # (2023)

        attribute :edition, :string # e1

        # A reapproved edition is a distinct document — "ASTM C1870-18(2024)"
        # and "ASTM C1870-18" have different hashes — so the marker has to
        # reach the slug as well as `==`, or they share a filename. So does a
        # sub-year edition: "ASTM D4814 - 16D" and "ASTM D4814 - 16E" are the
        # two documents the storefront sells. The reapproval's own mark
        # ("(R07)" as "R07") is lower-cased: the slug is all lower-case.
        def mr_number_with_part
          mr_join(super, (sub_year ? "sy#{sub_year.to_s.downcase}" : nil),
                  (reapproval ? "r#{reapproval.to_s.downcase}" : nil))
        end
      end
    end
  end
end
