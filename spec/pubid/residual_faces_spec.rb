# frozen_string_literal: true

# The residual designation faces of the storefront sets (pubid#917 #918 #919
# #920 #934 #938 #947) — the rows each flavour's own replay reported as
# unparseable, now read by the baked grammars.
#
# One row per admitted construct: parse → class → rendered form, plus the
# shared round-trip block (to_hash / from_hash, to_pubid_urn). A rendered form
# that differs from the input is a normalising parse — the storefront's face
# folding onto the canonical one — so every such row also asserts that the
# canonical face re-parses to itself.
RSpec.describe "Pubid residual faces (pubid#917 #918 #919 #920 #934 #947)" do
  TABLE = [
    # API — the part word abbreviated and joined by a space or a dash
    [Pubid::Api, "API RP 554 Part 1", "RecommendedPractice", "API RP 554"],
    [Pubid::Api, "API Std 520 Pt I", "Standard", "API STD 520"],
    [Pubid::Api, "API RP 554-Part 3", "RecommendedPractice", "API RP 554"],
    # API — the lettered annex of a bulletin
    [Pubid::Api, "API Bull 4719(b)", "Bulletin", "API BULL 4719"],
    # API — the additive supplement chain inside the designation
    [Pubid::Api, "API Spec 7-1-E1-A1", "Specification", "API SPEC 7-1-E1-A1"],
    [Pubid::Api, "API RP 5L3-A1-E1", "RecommendedPractice", "API RP 5L3-A1-E1"],
    [Pubid::Api, "API TR 21TR1-A2-A3", "TechnicalReport", "API TR 21TR1-A2-A3"],
    [Pubid::Api, "API Std 65-2-A1", "Standard", "API STD 65-2-A1"],
    # ASME — the interpretations sheet and the report word
    [Pubid::Asme, "ASME A17 INTERPS-1989", "Standard", "ASME A17-1989 INTERPS"],
    [Pubid::Asme, "ASME B89 REPORT-1990", "Standard", "ASME B89-1990 REPORT"],
    # ASME — the old ANS joint mark, with the code after a dash
    [Pubid::Asme, "ANS/ASME-58.22-2014", "Standard", "ANS/ASME 58.22-2014"],
    # ASME — the three-way copublisher chain of a plumbing product
    [Pubid::Asme, "ASSE 1002/ASME A112.1002/CSA B125.12-2020", "Standard",
     "ASSE 1002 /ASME A112.1002/CSA B125.12-2020"],
    # ASME — the translation edition's glued language code
    [Pubid::Asme, "ASME B31.3_ES (SPANISH)-2010", "Standard", "ASME B31.3-2010 (SPANISH)"],
    # ASME — the binder without the BIND word
    [Pubid::Asme, "ASME BPVC COMPLETE CODE-2021", "Standard", "ASME BPVC COMPLETE CODE-2021"],
    # ASME — the ASME mark printed before a joint designation
    [Pubid::Asme, "ASME API 579-2/ASME PTB-14-2009", "Standard",
     "API 579-2 /ASME PTB-14-2009"],
    [Pubid::Asme, "ASME CSA B44.10/ASME A17.10-2024", "Standard",
     "CSA B44.10 /ASME A17.10-2024"],
    # ISO — a supplement chain joined by a spaced plus, and a spaced
    # dotted-supplement date
    [Pubid::Iso, "ISO 9001:2015/AMD 1:2017 + COR 1:2018", "Corrigendum",
     "ISO 9001:2015/AMD 1:2017/COR 1:2018"],
    [Pubid::Iso, "ISO/IEC 9075-2:2016/Cor.2: 2022", "Corrigendum",
     "ISO/IEC 9075-2:2016/Cor 2:2022"],
    # IEC — the consolidated-edition range and the double part
    [Pubid::Iec, "IEC 60364-5-55:2008 Cons Ed 1-2", "InternationalStandard",
     "IEC 60364-5-55:2008 ED1-2"],
    [Pubid::Iec, "IEC/IEEE 60076-57:129:2017", "InternationalStandard",
     "IEC/IEEE 60076-57:129:2017"],
    # BSI — the slash adoption of an AAMI standard
    [Pubid::Bsi, "BS/AAMI ST79:2017", "AdoptedInternationalStandard", "BS AAMI ST79:2017"],
    # AAMI — the ANSI chain's glued reaffirmation and amendment join, its
    # two-digit reaffirmation and the PDF printing variant
    [Pubid::Aami, "ANSI/AAMI/ISO 13408-1:2008/R2017&A1:2013", "Standard",
     "ANSI/AAMI/ISO 13408-1:2008 (2017)&A1:2013"],
    [Pubid::Aami, "ANSI/AAMI/ISO 11137-2:2013 (R19)", "Standard",
     "ANSI/AAMI/ISO 11137-2:2013 (19)"],
    [Pubid::Aami, "ANSI/AAMI/ISO 15674:2016 (PDF)", "Standard",
     "ANSI/AAMI/ISO 15674:2016 (PDF)"],
    # SAE — the aerospace material specification cited without the SAE mark
    [Pubid::Sae, "AMS 4365", "Identifier", "SAE AMS4365"],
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
      expect { mod::Identifier.parse(input).to_pubid_urn }.not_to raise_error
    end
  end

  TABLE.each do |mod, input, _klass, rendered|
    next if rendered == input

    it "is a fixed point for the normalised #{input.inspect}" do
      expect(mod::Identifier.parse(rendered).to_s).to eq(rendered)
    end
  end

  describe "the facets the grammars now bind" do
    it "keeps API's supplement chain as the printed part" do
      expect(Pubid::Api::Identifier.parse("API Spec 7-1-E1-A1").part).to eq("1-E1-A1")
    end

    it "keeps ASME's interpretation and report words as the addendum" do
      expect(Pubid::Asme::Identifier.parse("ASME A17 INTERPS-1989").addendum).to eq("INTERPS")
      expect(Pubid::Asme::Identifier.parse("ASME B89 REPORT-1990").addendum).to eq("REPORT")
    end

    it "binds the translation edition's language, not a qualifier" do
      id = Pubid::Asme::Identifier.parse("ASME B31.3_ES (SPANISH)-2010")
      expect(id.language).to eq("SPANISH")
      expect(id.qualifier).to be_nil
      # The language facet is what keeps the Spanish edition's slug apart.
      expect(id.to_urn).to eq("urn:asme:asme:B31.3:2010:spanish")
    end

    it "reads the binder designation with the face the catalogue prints" do
      expect(Pubid::Asme::Identifier.parse("ASME BPVC COMPLETE CODE-2021").number)
        .to eq("BPVC COMPLETE CODE")
    end

    it "delegates the BSI slash adoption to the AAMI flavour" do
      base = Pubid::Bsi::Identifier.parse("BS/AAMI ST79:2017").base
      expect(base).to be_a(Pubid::Aami::Identifier)
      expect(base.to_s).to eq("AAMI ST79:2017")
    end

    it "keeps IEC's consolidated-edition range as the edition" do
      expect(Pubid::Iec::Identifier.parse("IEC 60364-5-55:2008 Cons Ed 1-2")
        .edition.number).to eq("1-2")
    end
  end

  describe "a bare designation routes to the flavour that owns it (pubid#938)" do
    ROUTING = [
      ["AMS 4365", Pubid::Sae],
      ["ASTM D6973-14R24", Pubid::Astm],
      ["ASHRAE 15-2024", Pubid::Ashrae],
      ["ASHRAE 62.1-2022", Pubid::Ashrae],
      # The guards that must keep their routing
      ["SAE AMS 4365", Pubid::Sae],
      ["NIST AMS 100-1", Pubid::Nist],
      ["TS 38.101", Pubid::Tgpp],
      ["UL 94", Pubid::Ul],
      ["NAS 1149", Pubid::Aia],
    ].freeze

    ROUTING.each do |input, flavour|
      it "routes #{input.inspect} to #{flavour}" do
        expect(Pubid.parse(input)).to be_a(flavour::Identifier)
      end
    end
  end

  describe "the named residuals" do
    # The stray space inside the ASME STP designation is a real catalogue
    # print (relaton-data-asme#1, `ASME STP- NU-015-2008`):
    # Parser.normalize_input folds it, while the raw grammar still refuses the
    # stray-space print.
    it "folds a stray space inside an ASME designator" do
      expect(Pubid::Asme::Identifier.parse("ASME STP- NU-015").to_s)
        .to eq("ASME STP-NU-015")
      expect { Pubid::Parg::Model.bound(:asme, "ASME STP- NU-015") }
        .to raise_error(Pubid::Errors::ParseError)
    end

    it "refuses a translation marker glued to an API designation" do
      expect { Pubid::Api::Identifier.parse("API Std 653-A1-Port") }
        .to raise_error(Pubid::Errors::ParseError)
    end
  end
end
