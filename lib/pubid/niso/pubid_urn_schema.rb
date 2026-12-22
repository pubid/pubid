# frozen_string_literal: true

module Pubid
  module Niso
    # The pubid-scheme URN of niso (issue #656; docs/URN-SCHEMES.adoc).
    PubidUrnSchema = Pubid::RactorSupport.shareable_value(Pubid::PubidUrn.define("niso") do
      # The base hash carries the date's degenerate year flat ("year").
      atom "year", "year"
      facet "year_first", "yearfirst", kind: :bool

      type "pubid:niso:identifier", "id"
      type "pubid:niso:rp", "rp"
      type "pubid:niso:tr", "tr"
    end)
  end
end
