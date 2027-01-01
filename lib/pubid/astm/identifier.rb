# frozen_string_literal: true

module Pubid
  module Astm
    class Identifier < Pubid::Identifier
      def self.parse(str)
        unless str.is_a?(String)
          raise Pubid::Errors::InvalidInputError,
                Pubid::INPUT_NOT_A_STRING_MESSAGE
        end

        if str.length > Pubid::MAX_INPUT_LENGTH
          raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
        end

        str = ::Pubid.utf8_input(str)

        builder = Builder.new

        parsed = Pubid::Parg::Model.bound(:astm, preparse(str))
        builder.build(parsed)
      end

      # The BSI catalogue's residual spellings (relaton-data-bsi#2,
      # pubid-grammar#226): each is the same document printed another way,
      # folded onto a spelling the grammar reads.
      #
      # - `ASTM AIIMASTM - BP-01-08` -> `ASTM BP01-08` (the AIIM/ASTM best
      #   practice, printed with both publisher marks glued)
      # - `ASTM D7365 - 09A(2015` -> `ASTM D7365 - 09A(2015)` (an unbalanced
      #   reapproval parenthesis in the catalogue's own string)
      AIIM_BP = "ASTM AIIMASTM - BP-01-08".freeze
      UNBALANCED_REAPPROVAL = /\A(ASTM .+\(\d{4})\z/

      # The DOI-slug spellings of relaton-data-astm (relaton-data-astm#1):
      # the ASTM Crossref deposit encodes the designation in its DOI suffix,
      # and the crawler read that suffix back verbatim. Each is the same
      # document's designation folded onto the printed form the grammar
      # reads — a normalising parse whose hash equals the printed form's.
      #
      # - `ASTM A441A441M-85` -> `ASTM A441/A441M-85` (dual unit, glued)
      # - `ASTM A0199/A0199` -> `ASTM A0199/A0199M` (dual unit's M dropped)
      # - `ASTM ISOASTM51026-15` -> `ASTM ISO/ASTM 51026-15`
      # - `ASTM ANSIASTMISO55000-24` -> `ASTM ANSI/ASTM/ISO 55000-24`
      # - `ASTM NACEASTMG0031-12` -> `ASTM NACE/ASTM G0031-12`
      # - `ASTM IEC/ASTM62885.6-18` -> `ASTM IEC/ASTM 62885-6-18`
      # - `ASTM 10.1520/IEC/ASTM62885.6-18` -> `ASTM IEC/ASTM 62885-6-18`
      #   (a DOI nested inside the suffix)
      # - `ASTM A0695-90B95E01` -> `ASTM A0695-90B(1995)E01` (unparenthesised
      #   two-digit reapproval year)
      # - `ASTM B0567-98R09A` -> `ASTM B0567-98(2009A)` (the reapproval's own
      #   sub-year)
      DOI_PREFIX = /\AASTM (?:10\.1520\/)+/i
      ISO_ASTM_GLUED = /\AASTM ISOASTM(\d+)/i
      ANSI_ASTM_ISO_GLUED = /\AASTM ANSIASTMISO(\d+)/i
      NACE_ASTM_GLUED = /\AASTM NACEASTM([A-Z]\d+)/i
      IEC_ASTM_PART_GLUED = /\AASTM IEC\/ASTM(\d+)\.(\d+)/i
      DUAL_UNIT_GLUED = /\AASTM ([A-G])(\d{3,4})\1\2M(-\d{2}.*)\z/
      DUAL_UNIT_MISSING_M = /\AASTM ([A-G])(\d{3,4})\/\1\2(-\d{2}.*)?\z/
      BARE_REAPPROVAL = /\AASTM ([A-G]\d{4}-\d{2})([A-E])(\d{2})E(\d+)\z/
      REAPPROVAL_SUB_YEAR = /\AASTM ([A-G]\d{4}-\d{2})R(\d{2})([A-Za-z])\z/

      def self.preparse(str)
        return "ASTM BP01-08" if str == AIIM_BP

        str = str.sub(UNBALANCED_REAPPROVAL, '\1)')
        str = str.sub(DOI_PREFIX, "ASTM ")
        str = str.sub(ISO_ASTM_GLUED, 'ASTM ISO/ASTM \1')
        str = str.sub(ANSI_ASTM_ISO_GLUED, 'ASTM ANSI/ASTM/ISO \1')
        str = str.sub(NACE_ASTM_GLUED, 'ASTM NACE/ASTM \1')
        str = str.sub(IEC_ASTM_PART_GLUED, 'ASTM IEC/ASTM \1-\2')
        str = str.sub(DUAL_UNIT_GLUED, 'ASTM \1\2/\1\2M\3')
        str = str.sub(DUAL_UNIT_MISSING_M, 'ASTM \1\2/\1\2M\3')
        if (m = BARE_REAPPROVAL.match(str))
          str = "ASTM #{m[1]}#{m[2]}(#{expand_year(m[3])})E#{m[4]}"
        end
        if (m = REAPPROVAL_SUB_YEAR.match(str))
          str = "ASTM #{m[1]}(#{expand_year(m[2])}#{m[3]})"
        end
        str
      end

      # A two-digit ASTM year: the 1900s from 51 (ASTM's 1951 floor) and the
      # 2000s below it.
      # @param two [String] a two-digit year
      # @return [String] the four-digit year
      def self.expand_year(two)
        n = two.to_i
        ((n >= 51 ? 1900 : 2000) + n).to_s
      end
    end
  end
end
