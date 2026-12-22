# frozen_string_literal: true

module Pubid
  module Nist
    module Identifiers
      # NBS Commercial Standards Monthly Identifier
      # Format: NBS CSM N where N is simple number
      # Example: "NBS CSM 1", "NBS CSM 40"
      class CommercialStandardsMonthly < Identifier
        TYPED_STAGES = Pubid::RactorSupport.shareable_value([
          Pubid::Components::TypedStage.new(
            abbr: ["CSM", "NBS CSM"],
            stage_code: "published",
            type_code: "csm",
          ),
        ].freeze)

        class << self
          def typed_stages
            TYPED_STAGES
          end

          def type
            { key: :csm,
            web: :commercial_standards_monthly, title: "Commercial Standards Monthly", short: "CSM" }
          end
        end

        def publisher
          "NBS"
        end

        # Always the normalized "CSM" code, regardless of the parsed series
        # (CS vNnN variants are routed here and stored with series "CS", but
        # must still render/serialize as CSM). Returns a Components::Code (not a
        # bare String): the lutaml-model key-value serializer reads attributes
        # through this public getter, so a String breaks to_hash for the
        # Code-typed :series attribute.
        def series
          Components::Code.new(value: "CSM")
        end

        def to_s(format = nil)
          # A caller passing `annotated:` reaches this positional parameter as
          # a Hash — Ruby converts keywords for a method that accepts none.
          # The same idiom `Identifiers::Base#to_s` uses. This renderer
          # ignores `format`, so only the flag is read.
          flags = plain_render_flags(format)

          result = "#{publisher} #{series}"

          # Proper Volume and Part components
          if volume && part
            result += " #{volume}#{part.to_s(:n_notation)}"
          # Legacy: Code-based number (fallback)
          elsif number
            result += " #{number}"
          # Legacy: Handle old volume+issue_number format
          elsif volume && issue_number
            vol_str = volume.is_a?(Pubid::Nist::Components::Volume) ? volume.to_s : "v#{volume}"
            result += " #{vol_str}n#{issue_number.number}"
          end

          annotate_plain_render(result, **flags)
        end
      end
    end
  end
end
