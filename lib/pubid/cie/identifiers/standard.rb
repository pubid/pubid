# frozen_string_literal: true

require "lutaml/model"

module Pubid
  module Cie
    module Identifiers
      # Standard identifier for CIE
      # Handles both legacy (pre-2001) and current (2001+) styles
      class Standard < SingleIdentifier
        include CodeAttributes # flat number/part/iteration/part_separator + #code_string

        attribute :s_prefix, :boolean, default: -> { false }
        # D-series marker (CIE D001-2006). Boolean default false so it is
        # canonicalized away for every non-D standard (round-trip contract).
        attribute :d_prefix, :boolean, default: -> { false }
        attribute :language, Components::Language
        attribute :stage, :string # DIS, DS

        def to_s(**opts)
          annotate_plain_render(render_plain, **opts)
        end

        # CIE Standard distinguishes S-prefixed standards (`CIE S 017`) from
        # plain (`CIE 015`), D-prefixed (`CIE D001`), and DIS-staged. The
        # generic mr_type looks at typed_stage, which CIE doesn't use, so
        # without this override the `S`/`D`/stage marker would be lost in MR.
        def mr_type
          return stage.downcase if stage
          return "d" if d_prefix
          return "s" if s_prefix

          nil
        end

        private

        # The plain composition, extracted verbatim from `to_s`. It has two
        # early returns (the slash_colon language form and the legacy
        # bare slash-year form), and `to_s` needs a single exit to wrap.
        def render_plain
          parts = ["CIE"]

          # Stage (DIS/DS) before code if present
          parts << stage if stage

          if d_prefix
            # D-series: the D is attached to the code (no space): CIE D001
            parts << "D#{code_string}"
          else
            # S prefix
            parts << "S" if s_prefix

            # Code
            parts << code_string if number
          end

          # Build initial result from parts
          result = parts.join(" ")

          # Language (slash format without year) - appended before date
          if language && language.format == "slash"
            result += "/#{language.code}"
          end

          # Language (slash_colon format with year) - language/colon/year as unit
          if language && language.format == "slash_colon"
            result += "/#{language.code}#{":#{year}" if year}"
            return result # Year already added
          end

          # Bare slash-year (legacy, no language): CIE S 007/1998
          if year && style == "slash"
            result += "/#{year}"
            return result
          end

          # Date with separator (for non-slash-colon formats)
          if year
            result += "#{date_sep_char}#{year}"
          end

          # Language (parenthetical formats) - comes after date
          if language && !["slash", "slash_colon"].include?(language.format)
            result += language.to_s
          end

          result
        end
      end
    end
  end
end
