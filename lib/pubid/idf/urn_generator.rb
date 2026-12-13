# frozen_string_literal: true

module Pubid
  module Idf
    class UrnGenerator < Pubid::UrnGenerator::Base
      def urn_type
        return nil unless identifier.type

        # A URN carries no spaces ("AWI RM" -> "awirm").
        identifier.type.abbr.to_s.downcase.delete(" ")
      end

      def generate
        # A supplement's URN is its base document's URN plus the
        # supplement layer, root first ("urn:idf:146:2003:amd:1:2023"),
        # the ISO URN's supplement convention. Built from the supplement's
        # own ordinal and year it lost the base, and two supplements of
        # different documents shared one URN (pubid#827).
        if identifier.is_a?(SupplementIdentifier) && identifier.base
          return supplement_urn
        end

        parts = ["urn", "idf"]
        parts << urn_number if urn_number
        parts << urn_part if urn_part
        parts << urn_subpart if urn_subpart
        parts << urn_year if urn_year
        parts << iteration_part if iteration_part
        parts << urn_edition if urn_edition
        parts << urn_type if urn_type

        if identifier.publisher
          parts[1] = identifier.publisher.render(context: URN_CONTEXT)
        end

        if identifier.copublishers&.any?
          copubs = identifier.copublishers.map { |cp| cp.render(context: URN_CONTEXT) }
          parts[1] = "#{parts[1]}-#{copubs.join('-')}"
        end

        parts.concat(language_parts)

        parts.join(":")
      end

      private

      # The base's URN (its trailing empty fields dropped), then the
      # supplement's type, ordinal, iteration, year, then the languages.
      def supplement_urn
        parts = [base_urn, urn_type, identifier.number, iteration_part]
        parts << urn_year
        parts.concat(language_parts)
        parts.compact.join(":")
      end

      def base_urn
        self.class.new(identifier.base).generate.sub(/:+\z/, "")
      end

      # The stage iteration segment ("iter-2").
      def iteration_part
        return nil unless identifier.stage_iteration

        "iter-#{identifier.stage_iteration.number}"
      end

      def language_parts
        return [] unless identifier.languages&.any?

        [identifier.languages.map(&:code).join(",")]
      end
    end
  end
end
