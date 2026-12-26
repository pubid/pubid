# frozen_string_literal: true

module Pubid
  module Aami
    # The pubid-scheme URN of AAMI (pubid#921).
    #
    #   AAMI TIR30:2011 (2016)          → urn:pubid:aami:std:30:series-TIR:year-2011:reaff-2016
    #   AAMI/IEC TIR80001-2-7:2014      → urn:pubid:aami:std:80001-2-7:series-TIR:year-2014:co-IEC
    #   AAMI HIT1000-4(PS):2020         → urn:pubid:aami:std:1000-4:series-HIT:year-2020:ps-PS
    #
    # The number is the core of the only type. The series, the reaffirmation
    # and the publisher group are atoms; the (PS) mark is one too — it names
    # a different printing of the document.
    PubidUrnSchema = Pubid::RactorSupport.shareable_value(Pubid::PubidUrn.define("aami") do
      atom "series", "series"
      atom "year", "year"
      atom "reaffirmation", "reaff"
      atom "ps_marker", "ps"
      atom "copublishers.*.body", "co"
      atom "accreditors.*.body", "acc"
      atom "publisher.body", "pub"

      type "pubid:aami:standard", "std"
      type "pubid:aami:identifier", "id"
    end)
  end
end
