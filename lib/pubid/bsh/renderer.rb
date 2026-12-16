# frozen_string_literal: true

module Pubid
  module Bsh
    class Renderer < ::Pubid::Renderers::Base
      PUBLISHER = "BSH"

      def render(context: nil, **opts)
        "#{PUBLISHER} #{@id.number}"
      end
    end
  end
end
