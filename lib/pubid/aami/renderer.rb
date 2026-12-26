# frozen_string_literal: true

module Pubid
  module Aami
    # Human-readable renderer for AAMI identifiers.
    #
    # Produces strings like:
    #   "AAMI TIR30:2011 (2016)"
    #   "AAMI/IEC TIR80001-2-7:2014"
    #   "AAMI/ISO/IEC Guide 63:2019"
    #   "AAMI HIT1000-4(PS):2020"
    #
    # Registered as the `:human` format in the AAMI format registry.
    class Renderer < ::Pubid::Renderers::Base
      def render(context: nil, **opts)
        id = @id
        result = +""
        result << (publisher_group(id) || "")
        result << " "
        result << "#{id.series}" if id.series
        result << id.number.to_s if id.number
        result << "(#{id.ps_marker})" if id.ps_marker
        result << ":#{id.year}" if id.year
        result << " (#{id.reaffirmation})" if id.reaffirmation
        # The tails, in the order the store prints them: the amendment chain
        # (each component carries its own separator), the printing variant,
        # the adoption note, a named corrigendum, the prose amendment
        # annotation and the register's currency tag.
        Array(id.amendments).each { |amendment| result << amendment.to_s }
        result << " (#{id.variant})" if id.variant
        result << " (#{id.adoption})" if id.adoption
        result << " #{id.corrigendum}" if id.corrigendum
        result << " #{id.amendments_note}" if id.amendments_note
        result << " [#{id.historical}]" if id.historical
        result
      end

      private

      # "AAMI", "AAMI/IEC", "AAMI/ISO/IEC" — and the ANSI accreditation chain
      # before the mark: "ANSI/AAMI/IEC".
      def publisher_group(id)
        group = Array(id.accreditors).map(&:to_s)
        group << (id.publisher ? id.publisher.to_s : "AAMI")
        Array(id.copublishers).each { |c| group << c.to_s }
        group.reject(&:empty?).join("/")
      end
    end
  end
end
