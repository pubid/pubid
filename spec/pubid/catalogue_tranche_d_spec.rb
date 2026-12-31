# frozen_string_literal: true

require "spec_helper"

# pubid#912 Tranche D — the foreign-flavour rows of relaton-data-bsi#2 under
# the owner-approved policy of pubid-grammar#226: the residual ASTM, ASME,
# SAE, API, ISO and CSA catalogue spellings normalized to the canonical form
# each owner's grammar reads.
RSpec.describe "Catalogue Tranche D (pubid-grammar#226)" do
  TABLE = [
    # ASTM — the AIIM/ASTM best practice and the unbalanced reapproval paren
    [Pubid::Astm, "ASTM AIIMASTM - BP-01-08", "Standard", "ASTM BP01-08"],
    [Pubid::Astm, "ASTM D7365 - 09A(2015", "Standard", "ASTM D7365-09A(2015)"],
    # ASME — special notice, OMa code, colon-space metric year, interpretation
    [Pubid::Asme, "ASME A18.1 Special Notice", "Standard", "ASME A18.1 Notice"],
    [Pubid::Asme, "ASME OMa Code Addenda (09/02)", "Standard", "ASME OMCode Addenda (09/02)"],
    [Pubid::Asme, "ASME B56.11.6: 1992M (R00)", "Standard", "ASME B56.11.6M-1992 (R00)"],
    [Pubid::Asme, "ASME A17.1 Interpret NO.29 2006-2007", "Standard", "ASME A17.1 Interpret 29"],
    [Pubid::Asme, "ASME B16. 9:2001", "Standard", "ASME B16.9-2001"],
    [Pubid::Asme, "ASME RA-Sc:2007(Addenda to RA-S:2002)", "Standard",
     "ASME RA-Sc-2007 (Addenda to RA-S:2002)"],
    # SAE — GEIA-STD, two-digit AIR year, JSTD, ANSI B92 spelling
    [Pubid::Sae, "SAE GEIAS E0001:2014", "Identifier", "SAE GEIA-STD-0001:2014"],
    [Pubid::Sae, "SAE AIR 869B:08", "Identifier", "SAE AIR869B:2008"],
    [Pubid::Sae, "SAE JSTD016_1995:2015", "Identifier", "SAE STD016:2015"],
    [Pubid::Sae, "SAE ANSI B92.2M:1989", "Identifier", "SAE ANSIB92.2M:1989"],
    # API — the year-less separator
    [Pubid::Api, "API STD 6AV1:", "Standard", "API STD 6AV1"],
    # ISO — the Advanced Access / media / SME product tails, the T0-4 / T2
    # typos, and the catalogue product suffixes of plain ISO rows
    [Pubid::Iso, "ISO/IEC 55002 Advanced Access", "InternationalStandard", "ISO/IEC 55002"],
    [Pubid::Iso, "ISO/IEC 55001 Advanced Access", "InternationalStandard", "ISO/IEC 55001"],
    [Pubid::Iso, "Advanced Access ISO/IEC 20000-1", "InternationalStandard", "ISO/IEC 20000-1"],
    [Pubid::Iso, "ISO 10303-108:2005 CD-ROM Ed 1", "InternationalStandard", "ISO 10303-108:2005"],
    [Pubid::Iso, "ISO/IEC 27001:2022 - SME", "InternationalStandard", "ISO/IEC 27001:2022"],
    [Pubid::Iso, "ISO/IEC T0-4:2010 Ed 1", "TechnicalReport", "ISO/IEC TR 0-4:2010"],
    [Pubid::Iso, "ISO/IEC T2:2012 ED1", "TechnicalReport", "ISO/IEC TR 2:2012"],
    [Pubid::Iso, "ISO 22301 Features and benefits-2016", "InternationalStandard", "ISO 22301"],
    [Pubid::Iso, "ISO 9001:2000 Insight Guidance CD", "InternationalStandard", "ISO 9001:2000"],
  ].freeze

  TABLE.each do |mod, input, klass, rendered|
    it "parses #{input.inspect} as #{klass} and renders #{rendered.inspect}" do
      id = mod::Identifier.parse(input)
      expect(id.class.name.split("::").last).to eq(klass)
      expect(id.to_s).to eq(rendered)
    end

    it "round-trips #{input.inspect} through to_hash and from_hash" do
      id = mod::Identifier.parse(input)
      hash = id.to_hash
      expect(mod::Identifier.from_hash(hash).to_hash).to eq(hash)
    end

    it "re-parses the normalised #{rendered.inspect} to the same hash" do
      id = mod::Identifier.parse(input)
      expect(mod::Identifier.parse(rendered).to_hash).to eq(id.to_hash)
    end
  end

  # The CSA-led dual designations the BSI catalogue prints reorder onto the
  # ASME-led canonical, which the ASME flavour owns.
  {
    "CSA B44.1-11/ASME A17.5:2011" => "ASME A17.5/CSA B44.1-2011",
    "CSA B44.9:23/ASME A17.9-2023" => "ASME A17.9/CSA B44.9-2023",
  }.each do |input, rendered|
    it "parses the CSA-led dual #{input.inspect} as the ASME canonical #{rendered.inspect}" do
      id = Pubid::Csa::Identifier.parse(input)
      expect(id).to be_a(Pubid::Asme::Identifiers::Standard)
      expect(id.to_s).to eq(rendered)
      expect(id.class.parse(rendered).to_hash).to eq(id.to_hash)
    end
  end
end
