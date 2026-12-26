# frozen_string_literal: true

module Pubid
  module Api
    class SingleIdentifier < Identifier
      # Generate URN for this identifier
      #
      # @return [String] URN representation

      # Stored as a plain string (always "API") so it round-trips through
      # to_hash/from_hash. Was a `def publisher` method, which made lutaml
      # serialize a String against the Components::Publisher attribute.
      attribute :publisher, :string, default: -> { "API" }

      # `number` and `part` are inherited as :string from
      # Pubid::Api::Identifier. There is deliberately no `code` attribute: one
      # existed here typed Components::Code, but nothing ever assigned it
      # (the parser emits no `:code` key), so it only misdirected
      # Renderer#code_portion away from the `number` the builder populates.
      attribute :year, :string
      attribute :reaffirmation, :string

      # The two tails API's catalogue prints after a date: an addendum
      # ("API SPEC 20E:2024 ADDENDUM 1 (11/26)", whose "+" face carries the
      # addendum's own year) and an errata ("API Std 594 Errata 1 (10/2026)").
      # Each names a different document, so each is identity. The edition tail
      # ("API RP 591:2026 ED7") is read by the grammar and not modelled yet —
      # pubid#937 owns that decision.
      attribute :addendum, :string
      attribute :errata, :string

      def self.reaffirmation_attributes
        %i[reaffirmation]
      end
    end
  end
end
