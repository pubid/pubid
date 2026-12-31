# frozen_string_literal: true

module Pubid
  module Api
    class Parser
      # Pre-parse ingestion normalization (R2): every parse path feeds
      # the grammar the same normalized string.
      #
      # The catalogue's `API STD 6AV1:` (relaton-data-bsi#2,
      # pubid-grammar#226) prints the year separator with no year after it;
      # the curated exception drops it so the designation parses undated.
      # Curated by exact printed id: another trailing colon (for example
      # `API MPMS CH.11.3.3.2:`) is still not an identifier.
      NO_YEAR_COLON_EXCEPTION = { "API STD 6AV1:" => "API STD 6AV1" }.freeze

      def self.normalize_input(input)
        # Normalize MPMP typo to MPMS
        normalized = input.gsub("API MPMP", "API MPMS")
        NO_YEAR_COLON_EXCEPTION.fetch(normalized, normalized)
      end
    end
  end
end
