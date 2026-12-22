# frozen_string_literal: true

module Pubid
  module Ccsds
    module Identifiers
      class Corrigendum < SupplementIdentifier
        # CCSDS Corrigendum typed stage
        TYPED_STAGES = Pubid::RactorSupport.shareable_value([
          Pubid::Components::TypedStage.new(
            abbr: ["Cor", "Corr"],
            stage_code: "published",
            type_code: "cor",
          ),
        ].freeze)

        # Type information for this identifier class
        #
        # @return [Hash] Type information with key, title, and short form
        def self.type
          { key: :cor,
            web: :corrigendum, title: "Corrigendum", short: "Cor" }
        end

        # The corrigendum sequence number is stored in the inherited `number`
        # attribute (mirroring ISO), so it serializes via Base's key_value as
        # { _type, number: '1', base: {...} } with no corrigendum-specific map.
        def to_s(**opts)
          base_str = base.to_s
          annotate_plain_render("#{base_str} Cor. #{number}", **opts)
        end

        def ==(other)
          return false unless other.is_a?(Corrigendum)

          base == other.base && number == other.number
        end
      end
    end
  end
end
