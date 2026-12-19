# frozen_string_literal: true

require "spec_helper"

RSpec.describe "CEN/CENELEC implicit IEC adoption — issue #249" do
  describe "implicit adoption by IEC number range" do
    it "treats EN 60038 as an adoption of IEC 60038" do
      parsed = Pubid::CenCenelec.parse("EN 60038")
      expect(parsed).to be_a(Pubid::CenCenelec::Identifiers::AdoptedEuropeanNorm)
      expect(parsed.to_s).to eq("EN 60038")
    end

    it "treats EN 79999 as IEC adoption (upper bound)" do
      parsed = Pubid::CenCenelec.parse("EN 79999")
      expect(parsed).to be_a(Pubid::CenCenelec::Identifiers::AdoptedEuropeanNorm)
    end

    it "does not treat EN 59999 as IEC adoption (just below range)" do
      parsed = Pubid::CenCenelec.parse("EN 59999")
      expect(parsed).to be_a(Pubid::CenCenelec::Identifiers::EuropeanNorm)
    end

    it "does not treat EN 80000 as IEC adoption (ambiguous range)" do
      parsed = Pubid::CenCenelec.parse("EN 80000-1")
      expect(parsed).to be_a(Pubid::CenCenelec::Identifiers::EuropeanNorm)
    end
  end


  describe "the printed designation (pubid#874)" do
    let(:implicit) { Pubid::CenCenelec.parse("EN 60065:2014") }
    let(:explicit) { Pubid::CenCenelec.parse("EN IEC 60065:2014") }

    it "renders the bare EN designation as printed" do
      expect(implicit.to_s).to eq("EN 60065:2014")
      expect(Pubid::CenCenelec.parse(implicit.to_s)).to eq(implicit)
    end

    it "keeps the adopted IEC identity and URN as the explicit form" do
      expect(implicit.to_urn).to eq("urn:cen:en:iec:60065:2014")
      expect(implicit).to eq(explicit)
      expect(implicit.hash).to eq(explicit.hash)
      expect(implicit.exclude(:implicit_adoption).to_hash)
        .to eq(explicit.to_hash)
    end

    it "records the spelling facet so from_hash round-trips the face" do
      expect(implicit.to_hash["implicit_adoption"]).to be(true)
      expect(explicit.to_hash).not_to have_key("implicit_adoption")
      rebuilt = Pubid::CenCenelec::Identifier.from_hash(implicit.to_hash)
      expect(rebuilt.to_s).to eq("EN 60065:2014")
      expect(rebuilt).to eq(implicit)
    end

    it "keeps the explicit form rendering with the IEC prefix" do
      expect(explicit.to_s).to eq("EN IEC 60065:2014")
    end

    it "round-trips the facet through the pubid-scheme URN" do
      expect(Pubid.parse_urn(implicit.to_pubid_urn).to_hash)
        .to eq(implicit.to_hash)
    end

    it "keeps the printed face in a BSI adoption wrapper" do
      expect(Pubid::Bsi.parse("BS EN 60065:2014+A11:2017").to_s)
        .to eq("BS EN 60065:2014+A11:2017")
    end
  end

  describe "explicit adoption still works" do
    it "parses EN ISO 9001 with explicit prefix" do
      parsed = Pubid::CenCenelec.parse("EN ISO 9001")
      expect(parsed).to be_a(Pubid::CenCenelec::Identifiers::AdoptedEuropeanNorm)
      expect(parsed.to_s).to eq("EN ISO 9001")
    end

    it "parses EN IEC 60038 with explicit prefix" do
      parsed = Pubid::CenCenelec.parse("EN IEC 60038")
      expect(parsed).to be_a(Pubid::CenCenelec::Identifiers::AdoptedEuropeanNorm)
    end
  end

  describe "other EN types are unaffected" do
    it "preserves EN Guide as a Guide (not implicit adoption)" do
      parsed = Pubid::CenCenelec.parse("EN Guide 2:2019")
      expect(parsed).to be_a(Pubid::CenCenelec::Identifiers::Guide)
    end

    it "preserves EN with part as EuropeanNorm" do
      parsed = Pubid::CenCenelec.parse("EN 29110-5-1-1:2015")
      expect(parsed).to be_a(Pubid::CenCenelec::Identifiers::EuropeanNorm)
    end
  end
end
