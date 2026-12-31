# frozen_string_literal: true

module Pubid
  module CenCenelec
    # The pubid-scheme URN of CEN/CENELEC (issue #670 completes the flavor;
    # docs/URN-SCHEMES.adoc).
    #
    #   EN 302 326-2 V2.2.1:2026  ->
    #   urn:pubid:cencenelec:en:302~20326:part-2:year-2026:v-~20V2.2.1
    #
    # The partial schema landed with GOST named the types a GOST adoption
    # can reach; this wave adds the rest of the flavor (CR, CWA, the two
    # harmonization documents, the prestandard, the specification, the
    # fragment and the guides) and the `subpart` and nested-date atoms. An
    # absent atom writes nothing, and every new atom sits after the ones
    # the GOST wave placed, so the URNs it publishes are unchanged. The
    # adopted document goes along +base+ and keeps its own flavor's schema;
    # a consolidated identifier has only its `identifiers`
    # (`urn:pubid:cencenelec:consol:ids-(cencenelec:en:14988:year-2017),…`).
    PubidUrnSchema = Pubid::RactorSupport.shareable_value(Pubid::PubidUrn.define("cencenelec") do
      atom "publisher", "pub"
      atom "copublishers", "co", kind: :list
      atom "part", "part"
      # The harmonization document's sheet column ("HD 120 S1:2003").
      atom "sheet", "sheet"
      atom "subpart", "subpart"
      atom "year", "year"
      atom "month", "month"
      atom "date.year", "dateyear"
      atom "date.month", "datemonth"
      atom "version", "v"
      atom "stage", "stage"
      atom "adopted", "adopted", kind: :id
      atom "identifiers", "ids", kind: :ids
      # The document graph (issue #806): the consolidated edge toward the
      # first member.
      atom "relations", "edges", kind: :edges
      # The edition token ("HD IEC 60364-8-81 ED1"): renders and serializes
      # since the wave-2 edition fix, so the URN places it too. Appended
      # last so no existing URN moves.
      atom "edition", "ed"
      # The interpretation sheet (pubid#865, "CLC/TS 50131-2-8:2012/
      # IS1:2014") and the draft-amendment suffix (pubid#866, "EN 55013:
      # 2013/FprAB:2015") sit after the edition. Appended so no existing
      # URN moves.
      atom "interpretation_sheet", "is"
      atom "interpretation_sheet_year", "isyear"
      atom "draft_amendment_stage", "damdstage"
      atom "draft_amendment_number", "damdnum"
      atom "draft_amendment_year", "damdyear"
      # The wave-2 faces (pubid#912 Tranche C): the sheet range
      # ("EN 60684-3-116 to 117:2003") and the IEC sheet on an adoption
      # ("EN 100114-1/1:1994"). Appended so no existing URN moves.
      atom "range_sep", "rangesep"
      atom "range_end", "rangeend"
      atom "sheet_number", "sheetnum"

      # The printed part separator ("HD 21.11" against "HD 60364-4-42"): a
      # spelling facet, so it rides the trailing facet group.
      facet "part_separator", "partsep"
      # The interpretation-sheet and draft-amendment joins are spelling
      # facets too ("/IS1:2014" against " IS1-2014", "/FprAB:2015" against
      # " FprAB").
      facet "interpretation_sheet_separator", "issep"
      facet "interpretation_sheet_year_separator", "isyearsep"
      facet "draft_amendment_separator", "damdsep"
      facet "draft_amendment_year_separator", "damdyearsep"
      # The printed bare-EN face of an implicit IEC adoption (pubid#874):
      # "EN 60065:2014" is the same adoption as "EN IEC 60065:2014".
      facet "implicit_adoption", "implicit", kind: :bool

      type "pubid:cencenelec:adopted-european-norm", "aen", core: []
      type "pubid:cencenelec:amendment", "amd"
      type "pubid:cencenelec:base", "base"
      type "pubid:cencenelec:cen-report", "cr"
      type "pubid:cencenelec:cen-workshop-agreement", "cwa"
      type "pubid:cencenelec:cenelec-harmonization-document", "chd"
      type "pubid:cencenelec:consolidated-identifier", "consol", core: []
      type "pubid:cencenelec:corrigendum", "cor"
      type "pubid:cencenelec:european-norm", "en"
      type "pubid:cencenelec:european-prestandard", "ep"
      type "pubid:cencenelec:european-specification", "es"
      type "pubid:cencenelec:fragment", "fragment"
      type "pubid:cencenelec:guide", "guide"
      type "pubid:cencenelec:harmonization-document", "hd"
      type "pubid:cencenelec:identifier", "id"
      type "pubid:cencenelec:technical-report", "tr"
      type "pubid:cencenelec:technical-specification", "ts"
      type "pubid:cencenelec:sheet-range", "srange"
      type "pubid:cencenelec:sheet-identifier", "sheet"
    end)
  end
end
