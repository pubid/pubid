# frozen_string_literal: true

module Pubid
  module Nema
    # Official-ish URN of a NEMA identifier (pubid-invented; NEMA has no
    # registered namespace):
    #
    #   NEMA MG 10070-2026            → urn:nema:10070:2026:series.MG:standard
    #   ANSI/NEMA C78.377-2017 (R2024) →
    #     urn:nema:377:2017:series.C78:affirm.R2024:copub.ansi:standard
    #   ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020) →
    #     urn:nema:201:2016:affirm.RA2020:copub.ansi-ashrae:stdword:standard
    class UrnGenerator < Pubid::UrnGenerator::Base
      def generate
        parts = ["urn", "nema"]
        parts << identifier.number.to_s if identifier.number
        parts << identifier.year.to_s if identifier.year
        parts << "series.#{identifier.series}" if identifier.series
        if identifier.affirmation_kind && identifier.affirmation_year
          parts << "affirm.#{identifier.affirmation_kind}#{identifier.affirmation_year}"
        end
        if identifier.copublishers&.any?
          chain = identifier.copublishers.map { |c| c.to_s.downcase }.join("-")
          parts << "copub.#{chain}"
        end
        parts << "stdword" if identifier.standard_keyword
        parts << identifier.class.type[:key].to_s if identifier.class.respond_to?(:type)
        parts.join(":")
      end
    end
  end
end
