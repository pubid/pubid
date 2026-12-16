# frozen_string_literal: true

require "spec_helper"

# The wave-3 relaton-data-evs#5 faces (the third tracker pass): the joint
# ISO/IEC/IEEE adoption, the typed ISO/IEC prefixes, the IEV paragraph
# part in parentheses, the modified-adoption marker, the draft
# amendment, the JUHEND/TBR/I-ETS families and the shop's ETS typos.
RSpec.describe "EVS wave-3 faces" do
  def parse(string)
    Pubid::Evs.parse(string)
  end

  describe "the joint ISO/IEC/IEEE adoption" do
    let(:id) { parse("EVS-ISO/IEC/IEEE 12207:2021") }

    it "keeps the joint org" do
      expect(id).to be_a(Pubid::Evs::Identifiers::InternationalAdoption)
      expect(id.intl_org).to eq("ISO/IEC/IEEE")
      expect(id.number).to eq("12207")
      expect(id.year).to eq("2021")
    end

    it "renders the printed face" do
      expect(id.to_s).to eq("EVS-ISO/IEC/IEEE 12207:2021")
    end

    it "round-trips through from_hash" do
      expect(Pubid::Evs::Identifier.from_hash(id.to_hash).to_s).to eq(id.to_s)
    end
  end

  describe "the typed ISO/IEC prefixes" do
    [
      "EVS-ISO/IEC TR 15271:1999",
      "EVS-ISO/IEC TR 19760:2006",
      "EVS-ISO/TR 13569:2006",
      "EVS-ISO/TR 15489-2:2004",
      "EVS-IEC/TR 61000-1-1:2000",
      "EVS-ISO/IEC Guide 99:2008",
    ].each do |face|
      it "parses and renders #{face}" do
        id = parse(face)
        expect(id).to be_a(Pubid::Evs::Identifiers::InternationalAdoption)
        expect(id.to_s).to eq(face)
        expect(Pubid::Evs::Identifier.from_hash(id.to_hash).to_s).to eq(face)
      end
    end

    it "keeps the printed prefix as the org token" do
      expect(parse("EVS-ISO/IEC TR 15271:1999").intl_org).to eq("ISO/IEC TR")
      expect(parse("EVS-ISO/TR 13569:2006").intl_org).to eq("ISO/TR")
      expect(parse("EVS-IEC/TR 61000-1-1:2000").intl_org).to eq("IEC/TR")
      expect(parse("EVS-ISO/IEC Guide 99:2008").intl_org).to eq("ISO/IEC Guide")
    end

    it "reads the multi-level part" do
      expect(parse("EVS-IEC/TR 61000-1-1:2000").part).to eq("1-1")
      expect(parse("EVS-IEC 60364-4-42:2003").part).to eq("4-42")
      expect(parse("EVS-IEC 60605-3-1:2006").part).to eq("3-1")
    end
  end

  describe "the IEV paragraph part in parentheses" do
    let(:id) { parse("EVS-IEC 60050(161):2000") }

    it "keeps the part" do
      expect(id.number).to eq("60050")
      expect(id.part).to eq("161")
      expect(id.year).to eq("2000")
    end

    it "renders the dash part canonically" do
      expect(id.to_s).to eq("EVS-IEC 60050-161:2000")
    end

    it "reads the amendment chains" do
      chain = parse("EVS-IEC 60050(702):2001+A1+A2+A3:2018")
      expect(chain.part).to eq("702")
      expect(chain.supplements.map(&:number)).to eq(%w[1 2 3])
      expect(chain.to_s).to eq("EVS-IEC 60050-702:2001+A1+A2+A3:2018")
    end

    it "round-trips through from_hash" do
      expect(Pubid::Evs::Identifier.from_hash(id.to_hash).to_s).to eq(id.to_s)
    end
  end

  describe "the modified-adoption marker" do
    let(:id) { parse("EVS-ISO 1928-MOD:2021") }

    it "sets the modification flag" do
      expect(id.modification).to be(true)
      expect(id.number).to eq("1928")
      expect(id.year).to eq("2021")
    end

    it "renders the marker" do
      expect(id.to_s).to eq("EVS-ISO 1928-MOD:2021")
    end

    it "leaves a plain adoption unmarked" do
      expect(parse("EVS-ISO 1928:2021").modification).to be(false)
    end

    it "round-trips through from_hash" do
      expect(Pubid::Evs::Identifier.from_hash(id.to_hash).to_s).to eq(id.to_s)
    end
  end

  describe "the draft amendment" do
    let(:id) { parse("EVS-ISO 6107:2021/prA1") }

    it "keeps the prA kind" do
      expect(id.supplements.first.kind).to eq("prA")
      expect(id.supplements.first.number).to eq("1")
      expect(id.supplements.first.amendment?).to be(true)
    end

    it "renders the face" do
      expect(id.to_s).to eq("EVS-ISO 6107:2021/prA1")
    end

    it "round-trips through from_hash" do
      expect(Pubid::Evs::Identifier.from_hash(id.to_hash).to_s).to eq(id.to_s)
    end
  end

  describe "the JUHEND guides" do
    let(:id) { parse("EVS JUHEND 1:1998") }

    it "is a plain standard with the JUHEND type" do
      expect(id).to be_a(Pubid::Evs::Identifiers::EstonianStandard)
      expect(id.evs_type).to eq("JUHEND")
      expect(id.separator).to eq(" ")
      expect(id.number).to eq("1")
    end

    it "renders the printed face" do
      expect(id.to_s).to eq("EVS JUHEND 1:1998")
      expect(parse("EVS JUHEND 10:2007/AC:2013").to_s).to eq("EVS JUHEND 10:2007/AC:2013")
    end

    it "round-trips through from_hash" do
      expect(Pubid::Evs::Identifier.from_hash(id.to_hash).to_s).to eq(id.to_s)
    end
  end

  describe "the TBR and I-ETS adoptions" do
    it "reads TBR with its edition and amendment" do
      tbr = parse("EVS-TBR 006:2001")
      expect(tbr.intl_org).to eq("TBR")
      expect(tbr.number).to eq("006")
      expect(parse("EVS-TBR 031 ed.1:2005").to_s).to eq("EVS-TBR 031 ed.1:2005")
      expect(parse("EVS-TBR 012/A1:2001").to_s).to eq("EVS-TBR 012/A1:2001")
    end

    it "reads the interim I-ETS" do
      iets = parse("EVS-I-ETS 300 131:2001")
      expect(iets.intl_org).to eq("I-ETS")
      expect(iets.to_s).to eq("EVS-I-ETS 300 131:2001")
    end

    it "round-trips through from_hash" do
      tbr = parse("EVS-TBR 031 ed.1:2005")
      expect(Pubid::Evs::Identifier.from_hash(tbr.to_hash).to_s).to eq(tbr.to_s)
    end
  end

  describe "the pubid-scheme URN" do
    it "places the edition and modification atoms" do
      ets = Pubid::Evs.parse("EVS-ETS 300 049-1 ed.1:1994")
      expect(Pubid.parse_urn(ets.to_pubid_urn).to_hash).to eq(ets.to_hash)
      tbr = Pubid::Evs.parse("EVS-TBR 031 ed.1:2005")
      expect(Pubid.parse_urn(tbr.to_pubid_urn).to_hash).to eq(tbr.to_hash)
      mod = Pubid::Evs.parse("EVS-ISO 1928-MOD:2021")
      expect(Pubid.parse_urn(mod.to_pubid_urn).to_hash).to eq(mod.to_hash)
    end
  end

  describe "the shop's ETS typos" do
    {
      "EVS-ETS 300 213 ed.1:" => "EVS-ETS 300 213 ed.1",
      "EVS-ETS 300 332 ed.2 .2006" => "EVS-ETS 300 332 ed.2:2006",
      "EVS-ETS 300 441 ed.1:1996:2005" => "EVS-ETS 300 441 ed.1:1996",
      "EVS-ETS 300 607-3 ed.4:200" => "EVS-ETS 300 607-3 ed.4:200",
      "EVS-ETS 300 910 ed..7:2006" => "EVS-ETS 300 910 ed.7:2006",
      "EVS-ETS 300 392.10-14:2000" => "EVS-ETS 300 392-10-14:2000",
    }.each do |face, canonical|
      it "normalizes #{face}" do
        id = parse(face)
        expect(id.to_s).to eq(canonical)
        expect(Pubid::Evs::Identifier.from_hash(id.to_hash).to_s).to eq(canonical)
      end
    end
  end
end
