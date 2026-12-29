# frozen_string_literal: true

module Pubid
  module Asme
    class Parser
      # The asme.org store prints a BPVC subdivision in words — "ASME BPVC
      # Section VIII Div. 1:2023" — where the catalogue designation is
      # dotted ("ASME BPVC.VIII.1-2023", the docidentifier relaton-data-asme
      # records). The product URL prints the same subdivision with dashes
      # ("BPVC-VIII-1"). Both normalize to the dotted spell the grammar
      # reads (pubid#916).
      ROMAN_SECTION = %w[XIII XII XI VIII VII VI IV IX X III II V I].join("|")

      VERBOSE_SECTION = /
        \A(?<head>ASME\s+BPVC)\s+(?i:Section)\s+
        (?<section>#{ROMAN_SECTION})\b
        (?:\s*,?\s*(?i:Division|Div\.?)\s*(?<division>\d)\b)?
      /x

      SUBDIVISION = /
        \A(?<head>ASME\s+BPVC)[.-]
        (?<section>#{ROMAN_SECTION})[.-](?<division>\d)\b
      /x

      # Pre-parse ingestion normalization: every parse path feeds the
      # grammar the same normalized string.
      def self.normalize_input(string)
        match = VERBOSE_SECTION.match(string) || SUBDIVISION.match(string)
        return string unless match

        "#{match[:head]}.#{subdivision(match)}#{match.post_match}"
      end

      def self.subdivision(match)
        division = match[:division] ? ".#{match[:division]}" : ""
        "#{match[:section]}#{division}"
      end
    end
  end
end
