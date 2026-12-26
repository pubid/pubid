# frozen_string_literal: true

module Pubid
  module Aia
    # Official-ish URN of an AIA identifier (pubid-invented; AIA has no
    # registered namespace):
    #
    #   NAS 1149                → urn:aia:part:1149:series.NAS
    #   NAS 1149 Rev 3          → urn:aia:part:1149:series.NAS:rev.3
    #   MS 24665RevA            → urn:aia:ms:24665:series.MS:rev.A
    #   NAS9300-003             → urn:aia:part:9300:series.NAS:dash.003
    #   NASM21143/2             → urn:aia:part:21143:series.NASM:style.2
    #   NAS1121-NAS1128         → urn:aia:part:1121:series.NAS:range.NAS1128
    #   AIA/NAS 979             → urn:aia:part:979:series.NAS:copub.AIA
    #   AIA R-017               → urn:aia:report:017:rseries.R
    #   AIA-07500-001           → urn:aia:spec:07500:series.AIA:dash.001
    #   SGC-1                   → urn:aia:spec:1:series.SGC
    class UrnGenerator < Pubid::UrnGenerator::Base
      def generate
        parts = ["urn", "aia", identifier.class.type[:key].to_s,
                 identifier.number.to_s]
        parts << "series.#{identifier.series}" if identifier.series
        parts << "dash.#{identifier.dash_number}" if identifier.dash_number
        parts << "style.#{identifier.style}" if identifier.style
        parts << "range.#{identifier.range_end}" if identifier.range_end
        parts << "rev.#{identifier.revision}" if identifier.revision
        parts << "rseries.#{identifier.report_series}" if
          identifier.report_series
        if identifier.copublishers&.any?
          parts << "copub.#{identifier.copublishers.map(&:to_s).join('-')}"
        end
        parts.join(":")
      end
    end
  end
end
