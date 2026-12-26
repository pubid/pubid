# frozen_string_literal: true

module Pubid
  module AsdStan
    # Human-readable renderer for ASD-STAN identifiers.
    #
    # Produces the printed faces:
    #   "ASD-STAN prEN 9100:2018"
    #   "ASD-STAN prEN 4650 P3"
    #   "ASD-STAN prEN 3014 P4-Corrigendum 1"
    #   "ASD-STAN EN 9110:2017"
    #   "ASD-STAN TR 9255 P2"
    #   "S1000D Issue 6.0"
    #   "S2000M 3.1"
    #   "ASD-STAN S 1000D"
    #   "ASD-STE100 Issue 8" / "ASD-STE100-Issue 8"
    #   "SM-0001 Issue C" / "SM-0001.01"
    #
    # Registered as the `:human` format in the ASD-STAN format registry.
    class Renderer < ::Pubid::Renderers::Base
      def render(context: nil, **opts)
        id = @id
        case id
        when Identifiers::IpsSpecification then render_ips(id)
        when Identifiers::SimplifiedTechnicalEnglish then render_ste(id)
        when Identifiers::SafetyManagementStandard then render_sms(id)
        else render_european(id)
        end
      end

      private

      # "ASD-STAN prEN 9100:2018", "ASD-STAN prEN 4650 P3",
      # "ASD-STAN prEN 3014 P4-Corrigendum 1", "ASD-STAN EN 9120".
      def render_european(id)
        result = +"#{id.publisher} #{id.class.type[:short]} #{id.number}"
        result << "#{id.date_separator || ':'}#{id.year}" if id.year
        result << " P#{id.provisional_edition}" if id.provisional_edition
        result << corrigendum_portion(id)
        result
      end

      # " - Corrigendum" or "-Corrigendum 1".
      def corrigendum_portion(id)
        return "" unless id.corrigendum

        result = +"#{id.corrigendum_separator || ' - '}#{id.corrigendum}"
        result << " #{id.corrigendum_number}" if id.corrigendum_number
        result
      end

      # "S1000D", "S1000D Issue 7", "S2000M 3.1", "ASD-STAN S 1000D".
      def render_ips(id)
        result = +""
        result << "#{id.publisher_prefix} " if id.publisher_prefix
        separator = id.code_separator || ""
        result << "S#{separator}#{id.number}#{id.spec_letter}"
        result << issue_portion(id)
        result
      end

      # "ASD-STE100", "ASD-STE100 Issue 8", "ASD-STE100-Issue 8".
      def render_ste(id)
        result = +"ASD-STE#{id.number}"
        result << issue_portion(id)
        result
      end

      # "SM-0001", "SM-0001 Issue C", "SM-0001.01".
      def render_sms(id)
        result = +"SM-#{id.number}"
        result << ".#{id.supplement}" if id.supplement
        result << issue_portion(id)
        result
      end

      # " Issue 7", " 3.1", "-Issue 8": the separator, the optional "Issue"
      # marker and its space, then the value.
      def issue_portion(id)
        return "" unless id.issue

        result = +"#{id.issue_separator || ' '}"
        if id.issue_marker
          result << "#{id.issue_marker} "
        end
        result << id.issue
        result
      end
    end
  end
end
