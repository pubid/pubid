# frozen_string_literal: true

require "lutaml/model"

module Pubid
  module CenCenelec
    module Identifiers
      class CenReport < SingleIdentifier
        attribute :type, Components::Type, default: -> { self.class.default_type }

        TYPED_STAGES = Pubid::RactorSupport.shareable_value([
          Components::TypedStage.new(
            code: :pubcr,
            stage_code: :published,
            type_code: :cr,
            abbr: ["CR"],
            name: "CEN Report",
            harmonized_stages: %w[60.00 60.60],
          ),
        ].freeze)

        def self.type
          { key: :cr,
            web: :cen_report, title: "CEN Report", short: "CR" }
        end
      end
    end
  end
end
