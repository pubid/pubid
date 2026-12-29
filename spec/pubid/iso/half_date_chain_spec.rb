# frozen_string_literal: true

require "spec_helper"

# The BSI storefront's space-attached supplement chain with a parenthesised
# month/year half-date (issue #918):
#
#   ISO/IEC 14443-2 AMD 1 CORR 1 (11/07)
#   ISO/IEC Guide 98-3 SUPP1 (11/08)
#
# The chain tokens (AMD/CORR/SUPP) rewrite onto the grammar's supplement
# abbreviations and the "(MM/YY)" half-date onto the grammar's month+year
# date, so the parsed identity is the canonical slash chain dated to the
# month: "ISO/IEC 14443-2/Amd 1/Cor 1:2007-11".
RSpec.describe "ISO space-attached supplement chain with (MM/YY) date" do
  describe "ISO/IEC 14443-2 AMD 1 CORR 1 (11/07)" do
    let(:id) { Pubid::Iso.parse("ISO/IEC 14443-2 AMD 1 CORR 1 (11/07)") }

    it "parses as a Corrigendum over the Amendment over the base standard" do
      expect(id).to be_a(Pubid::Iso::Identifiers::Corrigendum)
      expect(id.base).to be_a(Pubid::Iso::Identifiers::Amendment)
      expect(id.base.number).to eq("1")
      expect(id.base.base).to be_a(Pubid::Iso::Identifiers::InternationalStandard)
      expect(id.base.base.number).to eq("14443")
      expect(id.base.base.part).to eq("2")
    end

    it "carries the half-date as the corrigendum's month+year date" do
      expect(id.date.year).to eq("2007")
      expect(id.date.month).to eq("11")
    end

    it "renders the canonical slash chain dated to the month" do
      expect(id.to_s).to eq("ISO/IEC 14443-2/Amd 1/Cor 1:2007-11")
    end

    it "is the canonical chain's identity" do
      expect(id).to eq(Pubid::Iso.parse("ISO/IEC 14443-2/Amd 1/Cor 1:2007-11"))
    end

    it "round-trips by to_hash / from_hash" do
      expect(id.to_hash).to include(
        "_type" => "pubid:iso:corrigendum",
        "number" => "1",
        "year" => "2007",
        "month" => "11",
      )

      back = Pubid::Iso::Identifier.from_hash(id.to_hash)
      expect(back).to eq(id)
      expect(back.to_hash).to eq(id.to_hash)
      expect(Pubid::Iso.parse(id.to_s)).to eq(id)
    end

    it "emits a pubid-scheme URN that round-trips by to_hash" do
      urn = id.to_pubid_urn
      expect(urn).to eq(
        "urn:pubid:iso:is:14443:co-IEC:part-2:amd:1:co-IEC" \
        ":edges-amends-((iso:is:14443:co-IEC:part-2))" \
        ":cor:1:co-IEC:year-2007:month-11",
      )

      expect(Pubid.parse_urn(urn).to_hash).to eq(id.to_hash)
    end

    it "emits the official URN for the corrigendum layer" do
      expect(id.to_urn).to eq(
        "urn:iso:std:iso-iec:14443:-2:amd:1:v1:cor:1:2007:v1",
      )
    end
  end

  describe "ISO/IEC Guide 98-3 SUPP1 (11/08)" do
    let(:id) { Pubid::Iso.parse("ISO/IEC Guide 98-3 SUPP1 (11/08)") }

    it "parses as a Supplement over the Guide" do
      expect(id).to be_a(Pubid::Iso::Identifiers::Supplement)
      expect(id.number).to eq("1")
      expect(id.base).to be_a(Pubid::Iso::Identifiers::Guide)
      expect(id.base.number).to eq("98")
      expect(id.base.part).to eq("3")
    end

    it "carries the half-date as the supplement's month+year date" do
      expect(id.date.year).to eq("2008")
      expect(id.date.month).to eq("11")
    end

    it "renders the canonical slash supplement dated to the month" do
      expect(id.to_s).to eq("ISO/IEC Guide 98-3/Suppl 1:2008-11")
    end

    it "is the canonical supplement's identity" do
      expect(id).to eq(Pubid::Iso.parse("ISO/IEC Guide 98-3/Suppl 1:2008-11"))
    end

    it "round-trips by to_hash / from_hash" do
      back = Pubid::Iso::Identifier.from_hash(id.to_hash)
      expect(back).to eq(id)
      expect(back.to_hash).to eq(id.to_hash)
      expect(Pubid::Iso.parse(id.to_s)).to eq(id)
    end

    it "emits a pubid-scheme URN that round-trips by to_hash" do
      urn = id.to_pubid_urn
      expect(urn).to eq(
        "urn:pubid:iso:guide:98:co-IEC:part-3:sup:1:co-IEC" \
        ":year-2008:month-11",
      )

      expect(Pubid.parse_urn(urn).to_hash).to eq(id.to_hash)
    end

    it "emits the official URN for the supplement layer" do
      expect(id.to_urn).to eq(
        "urn:iso:std:iso-iec:guide:98:-3:sup:1:2008:v1",
      )
    end
  end

  it "parses both rows through Pubid.parse prefix routing" do
    expect(Pubid.parse("ISO/IEC 14443-2 AMD 1 CORR 1 (11/07)").to_s)
      .to eq("ISO/IEC 14443-2/Amd 1/Cor 1:2007-11")
    expect(Pubid.parse("ISO/IEC Guide 98-3 SUPP1 (11/08)").to_s)
      .to eq("ISO/IEC Guide 98-3/Suppl 1:2008-11")
  end

  it "leaves the slash chain spellings unchanged" do
    expect(Pubid::Iso.parse("ISO/IEC 9075-2:2016/Cor.2: 2022").to_s)
      .to eq("ISO/IEC 9075-2:2016/Cor 2:2022")
    expect(Pubid::Iso.parse("ISO 9001:2015/AMD 1:2017 + COR 1:2018").to_s)
      .to eq("ISO 9001:2015/AMD 1:2017/COR 1:2018")
  end
end
