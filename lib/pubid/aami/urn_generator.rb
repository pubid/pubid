# frozen_string_literal: true

module Pubid
  module Aami
    # Official-ish URN of an AAMI identifier (pubid-invented; AAMI has no
    # registered namespace):
    #
    #   AAMI TIR30:2011 (2016)       → urn:aami:30:2011:series.TIR:reaff.2016:standard
    #   AAMI/IEC TIR80001-2-7:2014   → urn:aami:80001-2-7:2014:series.TIR:copub.iec:standard
    class UrnGenerator < Pubid::UrnGenerator::Base
      def generate
        parts = ["urn", "aami"]
        parts << identifier.number.to_s if identifier.number
        parts << identifier.year.to_s if identifier.year
        parts << "series.#{identifier.series}" if identifier.series
        parts << "reaff.#{identifier.reaffirmation}" if identifier.reaffirmation
        parts << "ps.#{identifier.ps_marker}" if identifier.ps_marker
        if identifier.copublishers&.any?
          chain = identifier.copublishers.map { |c| c.to_s.downcase }.join("-")
          parts << "copub.#{chain}"
        end
        parts << identifier.class.type[:key].to_s if identifier.class.respond_to?(:type)
        parts.join(":")
      end
    end
  end
end
