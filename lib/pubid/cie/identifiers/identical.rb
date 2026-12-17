# frozen_string_literal: true

require "lutaml/model"

module Pubid
  module Cie
    module Identifiers
      # Identical identifier for CIE
      # Represents CIE identifiers with ISO reference
      # Examples:
      #   CIE S 006.1/1998 (ISO 16508:1999) - iteration with dot
      #   CIE S 014-4/E2007 - part with dash + language
      #   CIE S 008/E:2001 (ISO 8995-1:2002(E)) - language with colon year
      class Identical < SingleIdentifier
        include CodeAttributes # flat number/part/iteration/part_separator + #code_string

        attribute :s_prefix, :boolean, default: -> { false }
        attribute :language, Components::Language
        attribute :iso_reference, :string # The ISO identifier
        # Pipe-separated joint designation (CIE ... | ISO ...) instead of the
        # parenthesised identical form (CIE ... (ISO ...)).
        attribute :joint, :boolean, default: -> { false }

        equality_ignored :joint

        def to_s(**opts)
          parts = ["CIE"]

          # S prefix
          parts << "S" if s_prefix

          # Code
          parts << code_string if number

          result = parts.join(" ")

          # Language + Year combined for slash formats before ISO reference
          if language && (language.format == "slash_colon" || (language.format == "slash" && year && style != "slash"))
            # Render /E:YYYY or /EYYYY (language with year, no separate date separator)
            result += if language.format == "slash_colon"
                        "/#{language.code}#{":#{year}" if year}" # /E:2001
                      else
                        "/#{language.code}#{year}" # /E2007 (no colon)
                      end
          elsif language && language.format == "slash"
            # Language without year: /E
            result += "/#{language.code}"
          elsif year && style == "slash"
            # Legacy slash-year format without language: /1998
            result += "/#{year}"
          elsif year
            # Standard date with separator derived from style
            result += "#{date_sep_char}#{year}"
          end

          # Language (parenthetical) after date
          if language && language.format != "slash" && language.format != "slash_colon"
            result += language.to_s
          end

          # ISO reference
          if iso_reference
            result += if joint
                        " | ISO #{iso_reference}"
                      else
                        " (ISO #{iso_reference})"
                      end
          end

          annotate_plain_render(result, **opts)
        end
      end
    end
  end
end
