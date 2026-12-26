# frozen_string_literal: true

module Pubid
  module Api
    # Human-readable renderer for API identifiers.
    #
    # Produces strings like:
    #   "API Std 650"
    #   "API MPMS CH 4.1"
    #   "API 5L-2018"
    #
    # The renderer is registered as the +:human+ format in the API format
    # registry and invoked via +render(format: :human)+.
    class Renderer < ::Pubid::Renderers::Base
      def render(context: nil, **opts)
        id = @id

        case id
        when Identifiers::Mpms
          render_mpms(id)
        when Identifiers::TypelessStandard
          render_typeless(id)
        else
          render_default(id)
        end
      end

      private

      def product_tail(id)
        tail = +""
        tail << " #{id.addendum}" if id.addendum
        tail << " #{id.errata}" if id.errata
        tail
      end

      def render_default(id)
        parts = ["API"]

        # Add the type token (RP, STD, BULL, PUBL, SPEC, TR ...) if the leaf
        # defines one. `type_string` is a plain METHOD on each leaf, never a
        # lutaml attribute, so the old `attributes.key?(:type_string)` guard
        # was always false and the token was dropped from every rendering.
        parts << id.type_string if id.respond_to?(:type_string) && id.type_string

        # Add code/number with part as one token
        parts << code_portion(id) if code_portion(id)

        result = parts.join(" ")
        result += "-#{id.year}" if id.year
        result += " (R#{id.reaffirmation})" if id.reaffirmation
        result + product_tail(id)
      end

      def render_mpms(id)
        parts = ["API", "MPMS"]

        # Add chapter
        parts << "CH #{id.number}" if id.number

        # Add section/subsection
        if id.section
          parts << ".#{id.section}"
          parts << ".#{id.subsection}" if id.subsection
        end

        # The year joins the designation with no space: "API MPMS CH
        # 11.3.3.2-1974". It used to ride the same " "-joined array as the
        # chapter, which printed "… 11.3.3.2 -1974" — a string the grammar
        # cannot read back (pubid#937's stray space).
        result = parts.join(" ").gsub(" .", ".")
        result += "-#{id.year}" if id.year

        result + product_tail(id)
      end

      def render_typeless(id)
        parts = ["API"]

        # Add code/number
        parts << code_portion(id) if code_portion(id)

        # The year joins the designation with no space ("API 510-2014"): it
        # used to ride the " "-joined array, which printed "API 510 -2014" —
        # a string the grammar cannot read back (pubid#937's stray space).
        result = parts.join(" ")
        result += "-#{id.year}" if id.year
        result += " (R#{id.reaffirmation})" if id.reaffirmation

        result + product_tail(id)
      end

      # The document number plus its part, as one token.
      #
      # This used to read a `code` attribute that NOTHING ever assigned — the
      # parser emits no `:code` key and the builder never sets one — so it
      # always returned nil and 163 of API's 193 corpus identifiers rendered
      # as the bare publisher "API". That string is both the document number
      # and the output filename, so they all collapsed onto each other.
      # `number` is what Builder#cast actually populates.
      def code_portion(id)
        return nil unless id.number

        code_str = id.number.to_s
        code_str += "-#{id.part}" if id.part
        code_str
      end
    end
  end
end
