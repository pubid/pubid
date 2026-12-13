# frozen_string_literal: true

module Pubid
  module Niso
    # Human-readable renderer for NISO identifiers.
    #
    # Produces strings like "NISO RP-30-2020", and the 2005-2006 series'
    # year-first order "NISO RP-2005-02" (the year_first flag is identity).
    #
    # Registered as the `:human` format in the NISO format registry and
    # invoked via `render(format: :human)`.
    class Renderer < ::Pubid::Renderers::Base
      PUBLISHER = "NISO"

      def render(context: nil, **opts)
        id = @id
        year = id.date&.year.to_s
        number = id.number.to_s

        segments = (id.year_first ? [year, number] : [number, year]).reject(&:empty?)
        "#{PUBLISHER} #{type_word(id)}-#{segments.join('-')}"
      end

      private

      def type_word(id)
        case id
        when Identifiers::Tr then "TR"
        else "RP"
        end
      end
    end
  end
end
