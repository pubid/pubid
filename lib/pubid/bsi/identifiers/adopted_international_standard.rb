# frozen_string_literal: true

module Pubid
  module Bsi
    module Identifiers
      # AdoptedInternationalStandard wraps ISO/IEC identifiers directly
      # Example: "BS ISO 8601:2019" where ISO 8601:2019 is an ISO identifier object
      # Example: "BS IEC 62600:2020" where IEC 62600:2020 is an IEC identifier object
      class AdoptedInternationalStandard < BritishStandard
        include RootIdentity

        # The adopted ISO/IEC document, under the uniform parent accessor.
        # `#root` and `#base_document` are inherited and walk it.
        attribute :base, ::Pubid::Identifier, polymorphic: true
        attribute :edition, :string
        attribute :translation_lang, :string
        attribute :translation_upper, :string
        attribute :translation_suffix_type, :string # "version" or "Translation"
        # `reaffirmation_year` and `reaffirmation_attributes` are declared on
        # the BSI base (pubid#912) so the plain BS series carries the same
        # "(Rnn)" marker; the wrapper inherits both.
        attribute :expert_commentary, :boolean
        attribute :expert_commentary_topic, :string

        # Override self.type to return nil so this polymorphic wrapper is not
        # registered as a base type. Inherits `:bs` from BritishStandard which
        # would otherwise shadow it in Bsi.locate_type(:bs) auto-discovery.
        # AdoptedInternationalStandard is constructed explicitly by the builder,
        # not selected by type-code lookup.
        def self.type
          nil
        end

      end
    end
  end
end
