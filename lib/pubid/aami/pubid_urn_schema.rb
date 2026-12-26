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
    #
    # The store's tails that name a different document or printing are atoms
    # as well: the amendment chain (its columns are list atoms, one segment
    # per column, comma-joined in printed order), the printing variant and a
    # named corrigendum. The MOD adoption note, the prose "w/ AMDs …"
    # annotation and the register's "[HISTORICAL]" tag are not — a relation,
    # prose about the amendments and a record's currency do not identify a
    # document.
    PubidUrnSchema = Pubid::RactorSupport.shareable_value(Pubid::PubidUrn.define("aami") do
      atom "series", "series"
      atom "year", "year"
      atom "reaffirmation", "reaff"
      atom "ps_marker", "ps"
      atom "copublishers.*.body", "co"
      atom "accreditors.*.body", "acc"
      atom "publisher.body", "pub"
      atom "amendments.*.kind", "amdkind"
      atom "amendments.*.number", "amd"
      atom "amendments.*.year", "amdyear"
      atom "amendments.*.reaffirmation", "amdreaff"
      atom "variant", "variant"
      atom "corrigendum", "corrig"
      # Spelling only, in the trailing facet group: the separator an
      # amendment prints with, the MOD adoption note, the store's prose
      # amendment annotation and the register's currency tag.
      facet "amendments.*.separator", "amdsep"
      facet "adoption", "adoption"
      facet "amendments_note", "amdnote"
      facet "historical", "hist"

      type "pubid:aami:standard", "std"
      type "pubid:aami:identifier", "id"
    end)
  end
end
