# frozen_string_literal: true

module Pubid
  module CenCenelec
    class Parser
      # The catalogue's source-designation tail: the BSI storefront prints
      # an adopted norm's origin designation in parentheses and marks the
      # row "AS": "CEN ISO/TS 15694 (ISO/TS 15694:2004) AS". The source
      # repeats the adopted document, so the canonical designation is the
      # adoption itself, with the source's year ("CEN ISO/TS 15694:2004").
      SOURCE_DESIGNATION_TAIL =
        /\s*\((?<source>(?:ISO|IEC|CISPR)[^()]*)\)\s+AS\z/

      # Pre-parse ingestion normalizations (R2): every parse path feeds
      # the grammar the same normalized string.
      def self.normalize_input(input)
        # Normalize special dash characters
        normalized = input.gsub(/[\u2011\u00AD]/, "-")

        # Remove trailing hash symbols
        normalized = normalized.gsub(/#.*$/, "").strip

        # Filter out parenthetical notes (case-insensitive, multiple patterns)
        normalized = normalized.gsub(/\s*\([^)]*corrigendum[^)]*\)/i, "")

        # Normalize dash to slash in publisher combinations
        normalized = normalized.gsub("CEN-CLC", "CEN/CLC")
          .gsub("CLC-CEN", "CLC/CEN")
          .gsub("GUIDE", "Guide")

        strip_source_designation_tail(normalized)
      end

      # "CEN ISO/TS 15694 (ISO/TS 15694:2004) AS" -> "CEN ISO/TS 15694:2004":
      # the parenthesised source is the adopted document ("ISO/TS 15694:2004"),
      # and its year is the adoption's own when the designation does not
      # already carry one.
      def self.strip_source_designation_tail(string)
        match = SOURCE_DESIGNATION_TAIL.match(string)
        return string unless match

        prefix = match.pre_match
        year = match[:source][/:(\d{4})\z/, 1]
        return prefix unless year && prefix !~ /:\d{4}\z/

        "#{prefix}:#{year}"
      end
    end
  end
end
