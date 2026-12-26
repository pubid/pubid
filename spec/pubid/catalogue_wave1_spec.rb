# frozen_string_literal: true

# Catalogue wave 1 — the BSI storefront's printed faces for ASTM, SAE and
# ASME that the baked grammars read since pubid#914, #915 and #916.
#
# One row per admitted construct: parse → class → rendered form, plus the
# shared round-trip block (to_hash / from_hash, to_urn). A rendered form
# that differs from the input is a normalising parse — the storefront's
# spaced or typographic face folding onto the canonical one — so every
# such row also asserts that the canonical face re-parses to itself.
RSpec.describe "Pubid catalogue wave 1 (pubid#914 #915 #916)" do
  TABLE = [
    # ASTM — the spaced designation dash (38,058 catalogue rows)
    [Pubid::Astm, "ASTM D4175 - 23a", "Standard", "ASTM D4175-23a"],
    [Pubid::Astm, "ASTM D4585/D4585M -25", "Standard", "ASTM D4585/D4585M-25"],
    [Pubid::Astm, "ASTM A182/A182M- 11", "Standard", "ASTM A182/A182M-11"],
    [Pubid::Astm, "ASTM D6499 -18", "Standard", "ASTM D6499-18"],
    # ASTM — the typographic dashes the catalogue prints
    [Pubid::Astm, "ASTM D396 − 18", "Standard", "ASTM D396-18"],
    [Pubid::Astm, "ASTM B941 – 24", "Standard", "ASTM B941-24"],
    # ASTM — the spaced reaffirmation, the uppercase sub-year and edition
    [Pubid::Astm, "ASTM A204/A204M-17 (2022)", "Standard", "ASTM A204/A204M-17(2022)"],
    [Pubid::Astm, "ASTM A706/A706M - 08A", "Standard", "ASTM A706/A706M-08A"],
    [Pubid::Astm, "ASTM D4175 - 08bE1", "Standard", "ASTM D4175-08be1"],
    [Pubid::Astm, "ASTM A842 - 11A (2022) e1", "Standard", "ASTM A842-11A(2022)e1"],
    [Pubid::Astm, "ASTM F2194 - 16E1", "Standard", "ASTM F2194-16e1"],
    # ASTM — the metric M designation and the underscore dual unit
    [Pubid::Astm, "ASTM C1433M - 22", "Standard", "ASTM C1433/C1433M-22"],
    [Pubid::Astm, "ASTM D5982_D5982M - 24", "Standard", "ASTM D5982/D5982M-24"],
    # SAE — the publication year after the stabilised date (2,131 rows)
    [Pubid::Sae, "SAE J3117/2_202209:2022", "Identifier", "SAE J3117/2_202209"],
    [Pubid::Sae, "SAE J1132_197601:1976", "Identifier", "SAE J1132_197601"],
    [Pubid::Sae, "SAE J1744_199406:1994", "Identifier", "SAE J1744_199406"],
    # ASME — the colon year separator (753 rows)
    [Pubid::Asme, "ASME Y14.38:2007", "Standard", "ASME Y14.38-2007"],
    [Pubid::Asme, "ASME A112.1.3:2000", "Standard", "ASME A112.1.3-2000"],
    [Pubid::Asme, "ASME B31.1:2014", "Standard", "ASME B31.1-2014"],
    # ASME — the reaffirmation: 2-digit, and unspaced after the year
    [Pubid::Asme, "ASME B29.21M:1996 (R03)", "Standard", "ASME B29.21M-1996 (R03)"],
    [Pubid::Asme, "ASME B29.300-2015 (R2021)", "Standard", "ASME B29.300-2015 (R2021)"],
    [Pubid::Asme, "ASME B1.25-2019(R2024)", "Standard", "ASME B1.25-2019 (R2024)"],
    # ASME — the spaced year dash
    [Pubid::Asme, "ASME Y14.8 - 2022", "Standard", "ASME Y14.8-2022"],
  ].freeze

  TABLE.each do |mod, input, klass, rendered|
    it "parses #{input.inspect} as #{klass} and renders #{rendered.inspect}" do
      id = mod::Identifier.parse(input)
      expect(id.class.name.split("::").last).to eq(klass)
      expect(id.to_s).to eq(rendered)
    end

    it "round-trips #{input.inspect} through to_hash" do
      id = mod::Identifier.parse(input)
      hash = id.to_hash
      expect(mod::Identifier.from_hash(hash).to_hash).to eq(hash)
    end

    it "renders a pubid URN for #{input.inspect}" do
      expect { mod::Identifier.parse(input).to_pubid_urn }
        .not_to raise_error
    end
  end

  # A normalising parse must re-parse to itself: the canonical face is a
  # fixed point.
  TABLE.each do |mod, input, _klass, rendered|
    next if rendered == input

    it "is a fixed point for the normalised #{input.inspect}" do
      id = mod::Identifier.parse(rendered)
      expect(id.to_s).to eq(rendered)
    end
  end

  describe "the facets the grammars now bind" do
    it "keeps ASTM's uppercase sub-year verbatim" do
      expect(Pubid::Astm::Identifier.parse("ASTM A706/A706M - 08A").sub_year)
        .to eq("A")
    end

    it "reads the metric M designation as the dual-unit flag" do
      id = Pubid::Astm::Identifier.parse("ASTM C1433M - 22")
      expect(id.code.dual_m).to be(true)
      expect(id.number.to_s).to eq("1433")
    end

    it "reads the SAE stabilised date off the printed publication year" do
      id = Pubid::Sae::Identifier.parse("SAE J3117/2_202209:2022")
      expect(id.date.year).to eq(2022)
      expect(id.date.month).to eq(9)
    end

    it "refuses a SAE stabilised date and publication year that disagree" do
      expect { Pubid::Sae::Identifier.parse("SAE J3117/2_202209:2023") }
        .to raise_error(Pubid::Errors::ParseError, /disagree/)
    end

    it "keeps ASME's 2-digit reaffirmation digits" do
      expect(Pubid::Asme::Identifier.parse("ASME B29.21M:1996 (R03)").reaffirmation)
        .to eq("R03")
    end
  end
end

# The CECC BS E9… series (pubid#913): BS E<digits>[:year] stopped parsing
# around 2026-12-05 and the BSI index dropped its rows. The Tranche A round
# (pubid#924) restored the glued series letter; these rows pin it, one per
# catalogue spelling the series carries.
RSpec.describe "Pubid::Bsi CECC BS E9 series (pubid#913)" do
  TABLE = [
    ["BS E9006:1976", "BS E 9006:1976"],
    ["BS E9007:1975", "BS E 9007:1975"],
    ["BS E9063:1976", "BS E 9063:1976"],
    ["BS E9065:1976", "BS E 9065:1976"],
    ["BS E9070:1975", "BS E 9070:1975"],
    ["BS E9073", "BS E 9073"],
    ["BS E9073:1976", "BS E 9073:1976"],
    ["BS E9076", "BS E 9076"],
    ["BS E9110:1974", "BS E 9110:1974"],
    ["BS E9111:1975", "BS E 9111:1975"],
    ["BS E9113:1975", "BS E 9113:1975"],
    ["BS E9114", "BS E 9114"],
    ["BS E9114:1975", "BS E 9114:1975"],
    ["BS E9300:1975", "BS E 9300:1975"],
    ["BS E9371:1975", "BS E 9371:1975"],
    ["BS E9372:1976", "BS E 9372:1976"],
    ["BS E9375:1975", "BS E 9375:1975"],
  ].freeze

  TABLE.each do |input, rendered|
    it "parses #{input.inspect} and renders #{rendered.inspect}" do
      id = Pubid::Bsi::Identifier.parse(input)
      expect(id.class.name.split("::").last).to eq("AerospaceStandard")
      expect(id.prefix).to eq("E")
      expect(id.to_s).to eq(rendered)
    end

    it "round-trips #{input.inspect} through to_hash and its URN" do
      id = Pubid::Bsi::Identifier.parse(input)
      hash = id.to_hash
      expect(Pubid::Bsi::Identifier.from_hash(hash).to_hash).to eq(hash)
      expect { id.to_pubid_urn }.not_to raise_error
    end

    it "is a fixed point for the rendered #{rendered.inspect}" do
      expect(Pubid::Bsi::Identifier.parse(rendered).to_s).to eq(rendered)
    end
  end
end
