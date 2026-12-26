# frozen_string_literal: true

module Pubid
  module Aia
    module Identifiers
      # A National Aerospace Standard (NAS) part standard — the NAS prefix,
      # its inch-based (NASM) and metric (NAM) converted-MIL-spec siblings,
      # and the metric NA prefix:
      #
      # - NAS 1149, NAS488, NASM 24665, NAM 1113, NA0132
      # - NAS 1149 Rev 3, NAS9300-003, NASM21143/2, NAS1121-NAS1128
      # - AIA/NAS 979 (the joint face: AIA as co-publisher)
      class PartStandard < Pubid::Aia::Identifier
        def self.type
          { key: :part, title: "National Aerospace Standard", short: "NAS" }
        end
      end
    end
  end
end
