# frozen_string_literal: true

module Pubid
  module Evs
    # The pubid-scheme URN of evs (issue #656; docs/URN-SCHEMES.adoc).
    #
    # Declared from the doc's section: the atom, facet and type tables
    # below are the doc's design, conforming token-for-token.
    #
    # The supplement list is a collection (pubid#826), so its columns are
    # list atoms — one segment per column, the items comma-joined in the
    # order they print.
    PubidUrnSchema = Pubid::RactorSupport.shareable_value(Pubid::PubidUrn.define("evs") do
      atom "part", "part"
      atom "year", "year"
      atom "language", "lang"
      atom "evs_type", "evstype"
      atom "intl_org", "intlorg"
      atom "supplements.*.kind", "supkind"
      atom "supplements.*.number", "supnumber"
      atom "supplements.*.year", "supyear"
      # The "pr" of "prEVS-EN 100:2026": a draft is another document than
      # the published standard, so it is identity, not a facet (issue #656).
      atom "draft_prefix", "draftprefix", kind: :bool
      # The "MOD" of "EVS-ISO 1928-MOD:2021": the modified adoption is
      # another document than the plain adoption, so it is identity.
      # Appended last so no existing URN moves.
      atom "modification", "mod", kind: :bool
      # The ETSI edition ordinal ("EVS-ETS 300 049-1 ed.1:1994"): identity
      # like the kind. Appended after the wave-3 atoms so no existing URN
      # moves.
      atom "edition", "ed"

      facet "separator", "separator"
      facet "supplements.*.separator", "supseparator"

      type "pubid:evs:estonian-standard", "es"
      type "pubid:evs:identifier", "id"
      type "pubid:evs:international-adoption", "ia"
      type "pubid:evs:national-adoption", "na"
    end)
  end
end
