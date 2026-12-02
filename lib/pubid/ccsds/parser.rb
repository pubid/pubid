# frozen_string_literal: true

module Pubid
  module Ccsds
    # Parse-entry ingestion for the baked CCSDS grammar.
    class Parser
      GLUED_CORRIGENDUM = /\bCor\.(?=\d)/

      # Rewrites a glued corrigendum (`Cor.1`) onto the spaced face the
      # grammar reads (`Cor. 1`). A string the grammar already accepts is
      # returned unchanged.
      #
      # @param string [String] the identifier as the caller spelled it
      # @return [String] the identifier in the grammar's face
      def self.normalize_input(string)
        string.gsub(GLUED_CORRIGENDUM, "Cor. ")
      end
    end
  end
end
