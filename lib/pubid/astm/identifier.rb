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

      def self.preparse(str)
        return "ASTM BP01-08" if str == AIIM_BP

        str.sub(UNBALANCED_REAPPROVAL, '\1)')
      end
    end
  end
end
