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
