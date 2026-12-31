# frozen_string_literal: true

module Pubid
  module Bsi
    module Identifiers
      # Supplement Document Identifier
      # Contains a base identifier plus supplement parameters
      # Supports both forward and reverse formats:
      # Forward: "BS 1000:Supplement No. 1:1972", "BS 1722-1 Supplement No. 1:1974"
      # Reverse: "Supplement No. 1 (1970) to BS 1831:1969"
      class SupplementDocument < SingleIdentifier
        include RootIdentity

        attribute :base, ::Pubid::Identifier, polymorphic: true
        attribute :supplement_number, :string
        attribute :supplement_year, :integer
        attribute :supplement_type, :string, default: -> {
          "No."
        } # "No." or empty for "Supplement N"
        attribute :reverse_format, :boolean, default: false # true for "Supplement No. N (YEAR) to BS..."
        attribute :separator, :string, default: -> {
          ":"
        } # Separator before Supplement (":" or " ")
        # pubid#912 — the word BSI prints in place of "Supplement" for a
        # division-level document ("BS 2782 Introduction:1975",
        # "BS 1000:Auxiliaries:1974", "BS 5012 Division XVII:1923",
        # "BS 4657:Test Chart 2"). The free-text ordinal
        # ("Auxiliaries I(e)-1", "Test Chart 2") rides `supplement_number`.
        attribute :supplement_word, :string

        def publisher
          base&.publisher
        end

        # `publisher` is derived from `base` (the wrapper carries no
        # publisher of its own). Emitting it breaks the canonical hash and
        # the pubid-URN round-trip when the base carries a non-default
        # publisher (the CP series, pubid#912 Tranche B): default-omitted
        # on the parse path but re-emitted after from_hash materializes
        # the default. Drop it — `base` rebuilds it.
        def to_hash(*args)
          hash = super
          hash.delete("publisher") if hash.is_a?(::Hash)
          hash
        end

        def self.compact_hash(_model, hash)
          hash.delete("publisher") if hash.is_a?(::Hash)
        end
      end
    end
  end
end
