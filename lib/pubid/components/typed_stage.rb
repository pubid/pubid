# frozen_string_literal: true

module Pubid
  module Components
    # TypedStage component (combined stage + type, e.g. "DTR", "FDIS")
    #
    # Human render: typed-stage abbreviation with flavor-specific separator.
    # URN render: stage code (RFC 5141-bis: stage-XX.XX format handled by urn_generator).
    class TypedStage < Lutaml::Model::Serializable
      include ::Pubid::SubsetMatch
      include ::Pubid::EqualityIgnored

      attribute :name, :string
      attribute :code, :string
      attribute :type_code, :string
      attribute :stage_code, :string
      attribute :abbr, :string, collection: true
      attribute :harmonized_stages, :string, collection: true
      attribute :original_abbr, :string
      attribute :short_abbr, :string
      attribute :long_abbr, :string

      # `original_abbr` records the input spelling ("Amd.", "AMD", "DAmd"),
      # not the stage, so `==`, `hash` and `===` skip it (issue #656). It is
      # not serialized: the parse path keeps the input spelling and
      # `from_hash` rebuilds the canonical one, and the two ids must be ==.
      equality_ignored :original_abbr

      # A fresh mutable copy of this typed stage. The TYPED_STAGES arrays
      # are deep-frozen to be Ractor-shareable (pubid#886), so Object#dup
      # would share the frozen internal state and any later attribute
      # write (e.g. original_abbr=) would raise FrozenError.
      def mutable_copy
        self.class.new(
          name: name,
          code: code,
          type_code: type_code,
          stage_code: stage_code,
          abbr: abbr,
          harmonized_stages: harmonized_stages,
          original_abbr: original_abbr,
          short_abbr: short_abbr,
          long_abbr: long_abbr,
        )
      end

      def to_stage
        Stage.new(
          name: name,
          stage_code: stage_code,
          abbr: abbr.first,
          harmonized_stages: harmonized_stages,
        )
      end

      def to_type
        Type.new(
          name: name,
          type_code: type_code,
          abbr: abbr.first,
        )
      end

      def render(context: nil)
        return code.to_s if context&.urn? && code

        abbreviation(format_long: context&.stage_format_long || false)
      end

      def abbreviation(format_long: true)
        if format_long && long_abbr
          long_abbr
        elsif !format_long && short_abbr
          short_abbr
        else
          abbr.first
        end
      end

      def canonical_abbreviation
        abbr.first
      end
    end
  end
end
