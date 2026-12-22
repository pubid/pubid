# frozen_string_literal: true

module Pubid
  module Iec
    module Identifiers
      # Systems Reference Document identifier class
      # Single Responsibility: Represents IEC SRD documents
      class SystemsReferenceDocument < Base
        # Systems Reference Documents have SRD as type abbreviation
        TYPED_STAGES = Pubid::RactorSupport.shareable_value([
          Pubid::Components::TypedStage.new(
            code: :srd,
            stage_code: :published,
            type_code: :srd,
            abbr: ["SRD"],
            name: "Systems Reference Document",
            harmonized_stages: %w[60.00 60.60],
          ),
        ].freeze)

        def self.type
          { key: :srd,
            web: :systems_reference_document, title: "Systems Reference Document", short: "SRD" }
        end

      end
    end
  end
end
