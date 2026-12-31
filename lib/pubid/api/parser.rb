# frozen_string_literal: true

module Pubid
  module Api
    class Parser
      # Pre-parse ingestion normalization (R2): every parse path feeds
      # the grammar the same normalized string.
      #
      # The catalogue's `API STD 6AV1:` (relaton-data-bsi#2,
      # pubid-grammar#226) prints the year separator with no year after it;
      # the trailing colon is dropped so the designation parses undated.
      TRAILING_COLON = /:\z/

      def self.normalize_input(input)
        # Normalize MPMP typo to MPMS
        normalized = input.gsub("API MPMP", "API MPMS")
        return normalized unless normalized.match?(/:\z/) && !normalized.match?(/:\d{4}\z/)

        normalized.sub(TRAILING_COLON, "")
      end
    end
  end
end
