require "lutaml/model"
# frozen_string_literal: true

module Pubid
  module CenCenelec
    module Identifiers
      class Guide < SingleIdentifier
        attribute :type, Components::Type, default: -> { self.class.default_type }

        TYPED_STAGES = Pubid::RactorSupport.shareable_value([
          Components::TypedStage.new(
            code: :pubguide,
            stage_code: :published,
            type_code: :guide,
            abbr: ["Guide"],
            name: "Guide",
            harmonized_stages: %w[60.00 60.60],
          ),
        ].freeze)

        def self.type
          { key: :guide, title: "Guide", short: "Guide" }
        end
      end
    end
  end
end
