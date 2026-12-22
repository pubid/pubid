  module Pubid
    module CenPfs
      # The pubid-scheme URN schema, registered under the compiled
      # flavor key. The definition's declared namespace
      # ("cen") is the scheme's canonical
      # namespace; identifiers carry the scheme's wire tag, so their
      # pubid URNs encode through the scheme's own schema.
      PubidUrnSchema = Pubid::RactorSupport.shareable_value(Pubid::PubidUrn.define("cen_pfs") do
        atom "publisher", "pub"
        atom "copublishers", "co", kind: :list
        atom "part", "part"
        atom "sheet", "sheet"
        atom "year", "year"
        atom "version", "v"
        atom "stage", "stage"
        atom "adopted", "adopted", kind: :id
        atom "identifiers", "ids", kind: :ids
        # The document graph (issue #806): the consolidated edge toward the
        # first member.
        atom "relations", "edges", kind: :edges
        atom "edition", "ed"
        atom "interpretation_sheet", "is"
        atom "interpretation_sheet_year", "isyear"
        atom "draft_amendment_stage", "damdstage"
        atom "draft_amendment_number", "damdnum"
        atom "draft_amendment_year", "damdyear"
        facet "part_separator", "partsep"
        facet "interpretation_sheet_separator", "issep"
        facet "interpretation_sheet_year_separator", "isyearsep"
        facet "draft_amendment_separator", "damdsep"
        facet "draft_amendment_year_separator", "damdyearsep"
        type "pubid:cencenelec:adopted-european-norm", "aen", core: []
        type "pubid:cencenelec:amendment", "amd", core: []
        type "pubid:cencenelec:cen-report", "cr", core: []
        type "pubid:cencenelec:cen-workshop-agreement", "cwa", core: []
        type "pubid:cencenelec:consolidated-identifier", "consol", core: []
        type "pubid:cencenelec:corrigendum", "cor", core: []
        type "pubid:cencenelec:european-norm", "en", core: []
        type "pubid:cencenelec:european-prestandard", "ep", core: []
        type "pubid:cencenelec:european-specification", "es", core: []
        type "pubid:cencenelec:fragment", "fragment", core: []
        type "pubid:cencenelec:guide", "guide", core: []
        type "pubid:cencenelec:harmonization-document", "hd", core: []
        type "pubid:cencenelec:identifier", "id", core: []
        type "pubid:cencenelec:technical-report", "tr", core: []
        type "pubid:cencenelec:technical-specification", "ts", core: []
      end)
    end
  end
