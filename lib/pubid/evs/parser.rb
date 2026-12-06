# frozen_string_literal: true

module Pubid
  module Evs
    # Grammar for the printed EVS national-adoption reference, composed with
    # the CEN/CENELEC parser as an embedded atom (the same pattern ISO uses
    # for IDF joint identifiers, and IEEE for AIEE/IRE/NESC):
    #
    #   "EVS" ("-" | " ") <CEN identifier>
    #
    # The adopted portion is parsed by the real CEN grammar — publisher,
    # adopted org, number, parts, year, supplements, edition — and captured
    # as a structured :adopted subtree for the CEN builder.
    #
    #   "EVS-EN 18216:2026"            → {evs_separator, adopted: {publisher, number, year}}
    #   "EVS-EN ISO 9001:2015/A1:2024" → {evs_separator, adopted: {publisher, adopted_string, supplements}}
    #
    # The other two branches are the EVS grammar's own (data/parg/evs.json):
    # a direct ISO/IEC adoption ("EVS-ISO 9001:2015",
    # "EVS-ISO/IEC 20000-1:2013") and a plain Estonian standard
    # ("EVS 921:2019"), followed by the EVS-level supplements an EN
    # adoption leaves to the CEN spine:
    #
    #   "EVS-ISO 28000:2022+A1:2024" →
    #     {evs_separator, intl: {intl_org, number, year},
    #      supplements: [{supplement: {evs_amd: {
    #        supp_plus, amd_kind, amd_number, amd_year}}}]}
    #
    # The supplement list is a RUN in printed order (pubid#826): a chain
    # binds as more items of the same array, and the national annex is one
    # more item wherever it prints ("+A1+NA+A2:2021" is three).
    class Parser
    end
  end
end
