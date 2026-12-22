# frozen_string_literal: true

module Pubid
  module Nema
    # The pubid-scheme URN of NEMA (pubid#863).
    #
    #   NEMA MG 10070-2026 →
    #   urn:pubid:nema:std:10070:series-MG:year-2026:datesep-~20
    #
    # The number is the core of the only type. The series, the affirmation
    # mark and the publisher group are atoms; the printed separators are
    # spelling facets.
    PubidUrnSchema = Pubid::RactorSupport.shareable_value(Pubid::PubidUrn.define("nema") do
      atom "series", "series"
      atom "year", "year"
      atom "affirmation_kind", "affirm"
      atom "affirmation_year", "affirmyear"
      atom "copublishers.*.body", "co"
      atom "publisher.body", "pub"

      facet "series_separator", "seriessep"
      facet "date_separator", "datesep"
      facet "standard_keyword", "stdword"

      type "pubid:nema:standard", "std"
      type "pubid:nema:identifier", "id"
    end)
  end
end
