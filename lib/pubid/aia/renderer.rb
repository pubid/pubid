# frozen_string_literal: true

module Pubid
  module Aia
    # Human-readable renderer for AIA identifiers.
    #
    # Produces the printed faces:
    #   "NAS 1149", "NAS488", "NASM 24665", "NAM 1113", "NA0132"
    #   "MS 24665", "MS 24665RevA"
    #   "NAS 1149 Rev 3"
    #   "NAS9300-003", "NASM21143/2", "NAS1121-NAS1128"
    #   "SGC-1", "AIA R-017", "AIA-07500-001", "AIA/NAS 979"
    #
    # Registered as the `:human` format in the AIA format registry.
    class Renderer < ::Pubid::Renderers::Base
      def render(context: nil, **opts)
        id = @id
        case id
        when Identifiers::Report then render_report(id)
        when Identifiers::Specification then render_specification(id)
        else render_standard(id)
        end
      end

      private

      # "NAS 1149", "NAS9300-003", "NASM21143/2", "NAS1121-NAS1128",
      # "MS 24665RevA", "AIA/NAS 979".
      def render_standard(id)
        result = +copublisher_portion(id)
        result << "#{id.series}#{id.series_separator}#{id.number}"
        result << "-#{id.dash_number}" if id.dash_number
        result << "/#{id.style}" if id.style
        result << "-#{id.range_end}" if id.range_end
        result << "#{id.revision_marker}#{id.revision}" if id.revision
        result
      end

      # "AIA " when the standard is co-published ("AIA/NAS 979").
      def copublisher_portion(id)
        group = Array(id.copublishers).map(&:to_s)
        return "" if group.empty?

        "#{group.join('/')}/"
      end

      # "AIA R-017".
      def render_report(id)
        "AIA #{id.report_series}-#{id.number}"
      end

      # "AIA-07500-001", "SGC-1".
      def render_specification(id)
        result = +"#{id.series}-#{id.number}"
        result << "-#{id.dash_number}" if id.dash_number
        result
      end
    end
  end
end
