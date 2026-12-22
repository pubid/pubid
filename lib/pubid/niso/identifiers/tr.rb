# frozen_string_literal: true

module Pubid
  module Niso
    module Identifiers
      # NISO Technical Report — "NISO TR-06-2017".
      class Tr < Identifier
        TYPED_STAGES = Pubid::RactorSupport.shareable_value([
          Pubid::Components::TypedStage.new(
            code: :tr,
            stage_code: :published,
            type_code: :tr,
            abbr: ["TR"],
            name: "NISO Technical Report",
            harmonized_stages: [],
          ),
        ].freeze)

        def self.type
          { key: :tr,
            web: :tr, title: "NISO Technical Report", short: "TR" }
        end
      end
    end
  end
end
