# frozen_string_literal: true

module Pubid
  module Ul
    # Human-readable renderer for UL identifiers.
    #
    # Produces strings like:
    #   "UL 62368-1"
    #   "UL 62368-1:2020"
    #   "UL 486A-486B"
    #
    # Registered as the `:human` format in the UL format registry.
    class Renderer < ::Pubid::Renderers::Base
      def render(context: nil, **opts)
        id = @id
        # A fresh literal: `+(string)` returns the same mutable object when
        # the string is not frozen, so appending to it would write into the
        # publisher's own body.
        result = +""
        result << (id.publisher ? id.publisher.to_s : "UL")
        result << " "
        result << id.number.to_s if id.number
        result << ":#{id.year}" if id.year
        result
      end
    end
  end
end
