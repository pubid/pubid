# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Pubid::AsdStan identifiers (pubid#935)" do
  describe "the observed ASD-STAN designations" do
    it "parses the prEN provisional-edition face" do
      id = Pubid::AsdStan.parse("ASD-STAN prEN 4650 P3")

      expect(id).to be_a(Pubid::AsdStan::Identifiers::ProposedEuropeanStandard)
      expect(id.number).to eq("4650")
      expect(id.provisional_edition).to eq("3")
      expect(id.to_s).to eq("ASD-STAN prEN 4650 P3")
      expect(id.to_hash).to eq(
        "_type" => "pubid:asdstan:proposed-european-standard",
        "number" => "4650",
        "provisional_edition" => "3",
      )
    end

    it "parses the spaced corrigendum face" do
      id = Pubid::AsdStan.parse("ASD-STAN prEN 6128 P3 - Corrigendum")

      expect(id).to be_a(Pubid::AsdStan::Identifiers::ProposedEuropeanStandard)
      expect(id.corrigendum).to eq("Corrigendum")
      expect(id.to_s).to eq("ASD-STAN prEN 6128 P3 - Corrigendum")
    end

    it "parses the glued numbered corrigendum face" do
      id = Pubid::AsdStan.parse("ASD-STAN prEN 3014 P4-Corrigendum 1")

      expect(id.corrigendum_number).to eq("1")
      expect(id.corrigendum_separator).to eq("-")
      expect(id.to_s).to eq("ASD-STAN prEN 3014 P4-Corrigendum 1")
    end

    it "parses the published EN face" do
      id = Pubid::AsdStan.parse("ASD-STAN EN 9100:2018")

      expect(id).to be_a(Pubid::AsdStan::Identifiers::EuropeanStandard)
      expect(id.number).to eq("9100")
      expect(id.year).to eq("2018")
      expect(id.to_s).to eq("ASD-STAN EN 9100:2018")
      expect(id.to_hash).to eq(
        "_type" => "pubid:asdstan:european-standard",
        "number" => "9100",
        "year" => "2018",
      )
    end

    it "parses the technical report face" do
      id = Pubid::AsdStan.parse("ASD-STAN TR 9255 P2")

      expect(id).to be_a(Pubid::AsdStan::Identifiers::TechnicalReport)
      expect(id.to_s).to eq("ASD-STAN TR 9255 P2")
    end

    it "parses the S-Series IPS specification faces" do
      id = Pubid::AsdStan.parse("S1000D")

      expect(id).to be_a(Pubid::AsdStan::Identifiers::IpsSpecification)
      expect(id.number).to eq("1000")
      expect(id.spec_letter).to eq("D")
      expect(id.to_hash).to eq(
        "_type" => "pubid:asdstan:ips-specification",
        "number" => "1000",
        "spec_letter" => "D",
      )

      expect(Pubid::AsdStan.parse("S1000D Issue 6.0").issue).to eq("6.0")
      expect(Pubid::AsdStan.parse("S2000M 3.1").issue).to eq("3.1")
      expect(Pubid::AsdStan.parse("ASD-STAN S 1000D").to_s)
        .to eq("ASD-STAN S 1000D")
    end

    it "parses the Simplified Technical English faces" do
      id = Pubid::AsdStan.parse("ASD-STE100 Issue 8")

      expect(id).to be_a(Pubid::AsdStan::Identifiers::SimplifiedTechnicalEnglish)
      expect(id.number).to eq("100")
      expect(id.issue).to eq("8")
      expect(id.to_s).to eq("ASD-STE100 Issue 8")
      expect(Pubid::AsdStan.parse("ASD-STE100-Issue 8").to_s)
        .to eq("ASD-STE100-Issue 8")
    end

    it "parses the SMS safety-management faces" do
      id = Pubid::AsdStan.parse("SM-0001 Issue C")

      expect(id).to be_a(Pubid::AsdStan::Identifiers::SafetyManagementStandard)
      expect(id.issue).to eq("C")
      expect(id.to_s).to eq("SM-0001 Issue C")

      supplement = Pubid::AsdStan.parse("SM-0001.01")
      expect(supplement.supplement).to eq("01")
      expect(supplement.to_s).to eq("SM-0001.01")
    end

    it "rejects the DIN adoption print and a bare S code" do
      expect { Pubid::AsdStan.parse("DIN EN 9300-210:2026-04") }
        .to raise_error(Pubid::Errors::ParseError)
      expect { Pubid::AsdStan.parse("nonsense") }
        .to raise_error(Pubid::Errors::ParseError)
    end
  end

  describe "the round trip through the hash" do
    [
      "ASD-STAN prEN 4650 P3",
      "ASD-STAN prEN 6128 P3 - Corrigendum",
      "ASD-STAN EN 9100:2018",
      "ASD-STAN TR 9255 P2",
      "S1000D Issue 6.0",
      "ASD-STE100 Issue 8",
      "SM-0001 Issue C",
    ].each do |text|
      it "round-trips #{text}" do
        id = Pubid::AsdStan.parse(text)
        back = Pubid.from_hash(id.to_hash)

        expect(back).to eq(id)
        expect(back.to_s).to eq(id.to_s)
        expect(back.to_hash).to eq(id.to_hash)
      end
    end
  end

  describe "the official URN" do
    it "renders the prEN face with the provisional edition" do
      expect(Pubid::AsdStan.parse("ASD-STAN prEN 4650 P3").to_urn)
        .to eq("urn:asd-stan:pren:4650:p.3")
    end

    it "renders the EN face with the year" do
      expect(Pubid::AsdStan.parse("ASD-STAN EN 9100:2018").to_urn)
        .to eq("urn:asd-stan:en:9100:2018")
    end

    it "renders the IPS specification with its discipline letter and issue" do
      expect(Pubid::AsdStan.parse("S1000D Issue 6.0").to_urn)
        .to eq("urn:asd-stan:ips:1000:letter.D:issue.6.0")
    end

    it "renders the STE and SMS faces" do
      expect(Pubid::AsdStan.parse("ASD-STE100 Issue 8").to_urn)
        .to eq("urn:asd-stan:ste:100:issue.8")
      expect(Pubid::AsdStan.parse("SM-0001 Issue C").to_urn)
        .to eq("urn:asd-stan:sms:0001:issue.C")
    end
  end

  describe "routing" do
    it "routes the ASD-STAN-led designations to the flavor" do
      expect(Pubid.parse("ASD-STAN prEN 4650 P3"))
        .to be_a(Pubid::AsdStan::Identifier)
      expect(Pubid.parse("ASD-STAN EN 9100:2018"))
        .to be_a(Pubid::AsdStan::Identifier)
    end

    it "routes the S-Series IPS codes to the flavor" do
      expect(Pubid.parse("S1000D").class)
        .to eq(Pubid::AsdStan::Identifiers::IpsSpecification)
      expect(Pubid.parse("SX000i").class)
        .to eq(Pubid::AsdStan::Identifiers::IpsSpecification)
    end

    it "keeps the BSI national annex on its own flavor" do
      expect(Pubid.parse("NA to BS EN 1996-1-2:2005"))
        .to be_a(Pubid::Bsi::Identifier)
    end

    it "keeps the S-Series codes out of the AIA flavor" do
      expect { Pubid::Aia.parse("S1000D") }
        .to raise_error(Pubid::Errors::ParseError)
    end
  end

  describe "identity" do
    it "tells the spec letters apart" do
      expect(Pubid::AsdStan.parse("S1000D"))
        .not_to eq(Pubid::AsdStan.parse("S1000E"))
    end

    it "tells the provisional editions apart" do
      expect(Pubid::AsdStan.parse("ASD-STAN prEN 4650 P3"))
        .not_to eq(Pubid::AsdStan.parse("ASD-STAN prEN 4650 P4"))
    end

    it "skips the printed separators" do
      expect(Pubid::AsdStan.parse("ASD-STE100 Issue 8"))
        .to eq(Pubid::AsdStan.parse("ASD-STE100-Issue 8"))
      expect(Pubid::AsdStan.parse("S1000D"))
        .to eq(Pubid::AsdStan.parse("ASD-STAN S 1000D"))
    end
  end

  describe "the pubid-scheme URN" do
    it "round-trips every observed designation" do
      [
        "ASD-STAN prEN 4650 P3",
        "ASD-STAN prEN 6128 P3 - Corrigendum",
        "ASD-STAN EN 9100:2018",
        "ASD-STAN TR 9255 P2",
        "S1000D Issue 6.0",
        "ASD-STE100 Issue 8",
        "SM-0001 Issue C",
      ].each do |text|
        id = Pubid::AsdStan.parse(text)
        urn = id.to_pubid_urn

        expect(urn).to start_with("urn:pubid:asdstan:")
        expect(Pubid.parse_urn(urn).to_hash).to eq(id.to_hash)
      end
    end
  end
end
