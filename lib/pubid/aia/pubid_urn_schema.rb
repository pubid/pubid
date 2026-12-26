# frozen_string_literal: true

module Pubid
  module Aia
    # The pubid-scheme URN of AIA (pubid#936).
    #
    #   NAS 1149 Rev 3 →
    #   urn:pubid:aia:part:1149:series-NAS:rev-3
    #   NAS9300-003 →
    #   urn:pubid:aia:part:9300:series-NAS:dash-003
    #   AIA R-017 →
    #   urn:pubid:aia:report:017:rseries-R
    #   AIA/NAS 979 →
    #   urn:pubid:aia:part:979:series-NAS:co-AIA
    #
    # The number is the core of every type. The identity atoms are the
    # series token, the dash number, the style, the range end, the revision
    # and the report series letter; the series separator and the printed
    # revision marker are facets (spelling only).
    PubidUrnSchema = Pubid::RactorSupport.shareable_value(Pubid::PubidUrn.define("aia") do
      atom "series", "series"
      atom "dash_number", "dash"
      atom "style", "style"
      atom "range_end", "range"
      atom "revision", "rev"
      atom "report_series", "rseries"
      atom "copublishers.*.body", "co"
      atom "publisher.body", "pub"

      facet "series_separator", "seriessep"
      facet "revision_marker", "revmarker"

      type "pubid:aia:part-standard", "part"
      type "pubid:aia:military-standard", "ms"
      type "pubid:aia:report", "report"
      type "pubid:aia:specification", "spec"
      type "pubid:aia:identifier", "id"
    end)
  end
end
