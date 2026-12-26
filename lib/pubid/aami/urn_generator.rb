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
        # The amendment chain prints as one segment per column, the items
        # comma-joined in printed order — the same list shape the pubid-scheme
        # URN uses.
        amendments = Array(identifier.amendments)
        unless amendments.empty?
          parts << "amd.#{amendments.map { |a| "#{a.kind}#{a.number}" }.join(',')}"
          years = amendments.filter_map(&:year)
          parts << "amdyear.#{years.join(',')}" unless years.empty?
          reaffs = amendments.filter_map(&:reaffirmation)
          parts << "amdreaff.#{reaffs.join(',')}" unless reaffs.empty?
        end
        parts << "variant.#{identifier.variant.to_s.downcase.tr(' ', '-')}" if identifier.variant
        parts << "corrig.#{identifier.corrigendum.to_s.downcase.tr(' ', '-')}" if identifier.corrigendum
        parts << identifier.class.type[:key].to_s if identifier.class.respond_to?(:type)
        parts.join(":")
      end
    end
  end
end
