# frozen_string_literal: true

module Pubid
  module Niso
    module Identifiers
      # NISO Recommended Practice — "NISO RP-30-2020".
      #
      # `polymorphic_name` auto-derives "pubid:niso:rp" from the class name,
      # which serializes into the `_type` tag and drives from_hash dispatch
      # (see NISO_TYPE_MAP on the base Identifier).
      class Rp < Identifier
        TYPED_STAGES = Pubid::RactorSupport.shareable_value([
          Pubid::Components::TypedStage.new(
            code: :rp,
            stage_code: :published,
            type_code: :rp,
            abbr: ["RP"],
            name: "NISO Recommended Practice",
            harmonized_stages: [],
          ),
        ].freeze)

        def self.type
          { key: :rp,
            web: :rp, title: "NISO Recommended Practice", short: "RP" }
        end
      end
    end
  end
end
