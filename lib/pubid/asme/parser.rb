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

      # The BSI catalogue's residual ASME spellings (relaton-data-bsi#2,
      # pubid-grammar#226) normalized onto a spelling the grammar reads:
      #
      # - `ASME A18.1 Special Notice` -> `ASME A18.1 Notice`
      # - `ASME OMa Code Addenda (09/02)` -> `ASME OM Code Addenda (09/02)`
      # - `ASME A17.1 Interpret NO.29 2006-2007` -> `ASME A17.1 Interpret 29`
      # - `ASME B16. 9:2001` -> `ASME B16.9:2001`
      # - `ASME B56.11.6: 1992M (R00)` -> `ASME B56.11.6M:1992 (R00)`
      OMA_CODE = /\AASME OMa Code\b/
      INTERPRET_NO = /\bInterpret NO\.(\d+)(?:\s+\d{4}-\d{4})?\z/
      SPECIAL_NOTICE = /\sSpecial Notice\z/
      NUMBER_DOT_SPACE = /(\d)\.\s+(?=\d)/
      YEAR_SPACE_METRIC = /\A(ASME [A-Z0-9.]+): (\d{4})M(.*)\z/
      # The asme.org catalogue's stuck-space designation
      # (relaton-data-asme#1): the STP-NU product prints "STP- NU-015" as
      # its FullDesignator where the printed designation is "STP-NU-015"
      # ("ASME STP-NU-015-2008"). A space right after the leading code's dash
      # is the catalogue's print error, not a separator.
      STRAY_CODE_SPACE = /\A(ASME [A-Z]{2,})-\s+(?=[A-Z0-9])/

      def self.normalize_input(string)
        string = normalize_bpvc(string)
        string = string.sub(STRAY_CODE_SPACE, '\1-')
        string = string.sub(SPECIAL_NOTICE, " Notice")
        string = string.sub(OMA_CODE, "ASME OM Code")
        string = string.sub(INTERPRET_NO, 'Interpret \1')
        string = string.gsub(NUMBER_DOT_SPACE, '\1.')
        string.sub(YEAR_SPACE_METRIC) { "#{$1}M:#{$2}#{$3}" }
      end

      def self.normalize_bpvc(string)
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
