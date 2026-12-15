# frozen_string_literal: true

require "spec_helper"

# The EVS shop faces admitted by the widened grammar (pubid-grammar#187,
# relaton-data-evs#5): the ETSI ETS adoption, the EN ISP adoption, the
# home-grown series in parts, and the IS supplement.
RSpec.describe "EVS ETS, ISP and IS-supplement faces" do
  describe "the ETS adoption" do
    let(:ets) { Pubid::Evs.parse("EVS-ETS 300 049-1 ed.1:1994") }

    it "builds the direct adoption with the ETSI ordinal in the edition slot" do
      expect(ets).to be_a(Pubid::Evs::Identifiers::InternationalAdoption)
      expect(ets.intl_org).to eq("ETS")
      expect(ets.number).to eq("300 049")
      expect(ets.part).to eq("1")
      expect(ets.edition.value).to eq("1")
      expect(ets.year).to eq("1994")
    end

    it "renders the printed face verbatim" do
      expect(ets.to_s).to eq("EVS-ETS 300 049-1 ed.1:1994")
    end

    it "round-trips through from_hash" do
      back = Pubid.from_hash(ets.to_hash)
      expect(back).to eq(ets)
      expect(back.to_s).to eq("EVS-ETS 300 049-1 ed.1:1994")
    end

    it "keeps a part chain" do
      chain = Pubid::Evs.parse("EVS-ETS 300 392-10-10:2000")
      expect(chain.part).to eq("10-10")
      expect(chain.to_s).to eq("EVS-ETS 300 392-10-10:2000")
    end

    it "reads an edition-less ETS adoption" do
      plain = Pubid::Evs.parse("EVS-ETS 300 086:2003")
      expect(plain.edition).to be_nil
      expect(plain.number).to eq("300 086")
      expect(plain.to_s).to eq("EVS-ETS 300 086:2003")
    end

    it "normalises the optional space before the year" do
      expect(Pubid::Evs.parse("EVS-ETS 300 001 ed.3 :2006").to_s)
        .to eq("EVS-ETS 300 001 ed.3:2006")
      expect(Pubid::Evs.parse("EVS-ETS 300 279 :2004").to_s)
        .to eq("EVS-ETS 300 279:2004")
    end

    it "tells editions apart and keys them distinctly in the URN" do
      ed1 = Pubid::Evs.parse("EVS-ETS 300 001 ed.1:2006")
      ed2 = Pubid::Evs.parse("EVS-ETS 300 001 ed.2:2006")
      expect(ed1).not_to eq(ed2)
      expect(ed1.to_urn).to eq("urn:evs:ets:300 001:ed:1:2006")
      expect(ed2.to_urn).to eq("urn:evs:ets:300 001:ed:2:2006")
    end

    it "keeps an amendment printed after the year in the supplement list" do
      id = Pubid::Evs.parse("EVS-ETS 300 297:2001/A1:2002")
      expect(id.supplements.length).to eq(1)
      expect(id.supplements.first.kind).to eq("A")
      expect(id.supplements.first.number).to eq("1")
      expect(id.supplements.first.year).to eq("2002")
      expect(id.supplements.first.separator).to eq("/")
      expect(id.to_s).to eq("EVS-ETS 300 297:2001/A1:2002")
      expect(Pubid.from_hash(id.to_hash)).to eq(id)
    end

    it "keeps an amendment printed inside the face in the supplement list" do
      id = Pubid::Evs.parse("EVS-ETS 300 135/A1 ed.1:2006")
      expect(id.edition.value).to eq("1")
      expect(id.supplements.length).to eq(1)
      expect(id.supplements.first.kind).to eq("A")
      expect(id.supplements.first.number).to eq("1")
      expect(id.supplements.first.year).to be_nil
      expect(id.supplements.first.separator).to eq("/")
      # The supplement list prints after the body (the model's single home
      # for supplements), so the canonical face reorders the in-face
      # amendment of the three attested rows.
      expect(id.to_s).to eq("EVS-ETS 300 135 ed.1:2006/A1")
      expect(Pubid.from_hash(id.to_hash)).to eq(id)
    end
  end

  describe "the EN ISP adoption" do
    let(:isp) { Pubid::Evs.parse("EVS-EN ISP 10607-1:1999") }

    it "builds the direct adoption with the printed org token" do
      expect(isp).to be_a(Pubid::Evs::Identifiers::InternationalAdoption)
      expect(isp.intl_org).to eq("EN ISP")
      expect(isp.number).to eq("10607")
      expect(isp.part).to eq("1")
      expect(isp.year).to eq("1999")
    end

    it "renders the printed face verbatim" do
      expect(isp.to_s).to eq("EVS-EN ISP 10607-1:1999")
    end

    it "round-trips through from_hash" do
      back = Pubid.from_hash(isp.to_hash)
      expect(back).to eq(isp)
      expect(back.to_s).to eq("EVS-EN ISP 10607-1:1999")
    end

    it "reads another ISP part and keys its URN" do
      other = Pubid::Evs.parse("EVS-EN ISP 10608-4:2000")
      expect(other.part).to eq("4")
      expect(other.to_urn).to eq("urn:evs:en-isp:10608-4:2000")
    end
  end

  describe "the plain standard in parts" do
    let(:parted) { Pubid::Evs.parse("EVS 1991-4:2003") }

    it "keeps the part on the Estonian standard" do
      expect(parted).to be_a(Pubid::Evs::Identifiers::EstonianStandard)
      expect(parted.number).to eq("1991")
      expect(parted.part).to eq("4")
      expect(parted.year).to eq("2003")
    end

    it "renders the printed face verbatim" do
      expect(parted.to_s).to eq("EVS 1991-4:2003")
    end

    it "round-trips through from_hash" do
      back = Pubid.from_hash(parted.to_hash)
      expect(back).to eq(parted)
      expect(back.to_s).to eq("EVS 1991-4:2003")
    end

    it "keeps the whole dashed part chain" do
      chain = Pubid::Evs.parse("EVS 1992-1-1:2003")
      expect(chain.part).to eq("1-1")
      expect(chain.to_s).to eq("EVS 1992-1-1:2003")
    end

    it "keeps the part beside a supplement" do
      id = Pubid::Evs.parse("EVS 812-1:2013/A1:2016")
      expect(id.part).to eq("1")
      expect(id.supplements.first.number).to eq("1")
      expect(id.to_s).to eq("EVS 812-1:2013/A1:2016")
    end

    it "keys the part in the URN so parts do not collide" do
      expect(parted.to_urn).to eq("urn:evs:1991-4:2003")
      expect(Pubid::Evs.parse("EVS 812-1:2013").to_urn)
        .not_to eq(Pubid::Evs.parse("EVS 812-2:2013").to_urn)
    end
  end

  describe "the IS supplement" do
    let(:corrected) { Pubid::Evs.parse("EVS-EN 50131-1:2006/IS1:2009") }

    it "keeps the IS face as a supplement of its own kind" do
      expect(corrected.supplements.length).to eq(1)
      is = corrected.supplements.first
      expect(is.kind).to eq("IS")
      expect(is.number).to eq("1")
      expect(is.year).to eq("2009")
      expect(is.separator).to eq("/")
    end

    it "is not an amendment or a corrigendum" do
      is = corrected.supplements.first
      expect(is.amendment?).to be(false)
      expect(is.corrigendum?).to be(false)
    end

    it "renders the printed face verbatim" do
      expect(corrected.to_s).to eq("EVS-EN 50131-1:2006/IS1:2009")
    end

    it "round-trips through from_hash" do
      back = Pubid.from_hash(corrected.to_hash)
      expect(back).to eq(corrected)
      expect(back.to_s).to eq("EVS-EN 50131-1:2006/IS1:2009")
    end

    it "reads a second IS ordinal" do
      other = Pubid::Evs.parse("EVS-EN 55020:2007/IS2:2010")
      expect(other.supplements.first.number).to eq("2")
      expect(other.to_s).to eq("EVS-EN 55020:2007/IS2:2010")
      expect(other.to_urn).to eq("urn:evs:en:55020:2007:is:2:2010")
    end
  end
end
