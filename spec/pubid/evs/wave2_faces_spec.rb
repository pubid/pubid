# frozen_string_literal: true

require "spec_helper"

# The wave-2 relaton-data-evs#5 faces (pubid-grammar #190): the EN
# adoption of a sheet range / an IEC sheet / a slash-run bundle, and the
# EVS Guidelines companion publication.
RSpec.describe "EVS wave-2 faces" do
  describe "the EN sheet range" do
    let(:id) { Pubid::Evs.parse("EVS-EN 60684-3-100 kuni 105:2002") }

    it "wraps a CEN SheetRange base" do
      expect(id).to be_a(Pubid::Evs::Identifiers::NationalAdoption)
      expect(id.base).to be_a(Pubid::CenCenelec::Identifiers::SheetRange)
    end

    it "renders the printed face" do
      expect(id.to_s).to eq("EVS-EN 60684-3-100 kuni 105:2002")
    end

    it "keeps the range attributes" do
      expect(id.base.range_sep).to eq("kuni")
      expect(id.base.range_end).to eq("105")
    end

    it "round-trips through from_hash" do
      expect(Pubid::Evs::Identifier.from_hash(id.to_hash).to_s)
        .to eq(id.to_s)
    end
  end

  describe "the EN adoption of an IEC sheet" do
    let(:id) { Pubid::Evs.parse("EVS-EN 60695-2-1/0:2001") }

    it "wraps a CEN SheetIdentifier base" do
      expect(id.base).to be_a(Pubid::CenCenelec::Identifiers::SheetIdentifier)
      expect(id.base.sheet_number).to eq("0")
    end

    it "renders the slash face" do
      expect(id.to_s).to eq("EVS-EN 60695-2-1/0:2001")
    end

    it "round-trips through from_hash" do
      expect(Pubid::Evs::Identifier.from_hash(id.to_hash).to_s)
        .to eq(id.to_s)
    end
  end

  describe "the slash-run bundle" do
    let(:id) { Pubid::Evs.parse("EVS-EN 116205/116206/116204:2005") }

    it "wraps a CEN BundledIdentifier base" do
      expect(id.base).to be_a(Pubid::CenCenelec::Identifiers::BundledIdentifier)
      expect(id.base.bundle_numbers).to eq(%w[116206 116204])
    end

    it "renders the run" do
      expect(id.to_s).to eq("EVS-EN 116205/116206/116204:2005")
    end

    it "round-trips through from_hash" do
      expect(Pubid::Evs::Identifier.from_hash(id.to_hash).to_s)
        .to eq(id.to_s)
    end
  end

  describe "the Guidelines companion publication" do
    let(:id) { Pubid::Evs.parse("EVS 18001 Rakendusjuhised") }

    it "builds a Guidelines" do
      expect(id).to be_a(Pubid::Evs::Identifiers::Guidelines)
      expect(id.number).to eq("18001")
      expect(id.evs_word).to eq("Rakendusjuhised")
    end

    it "renders the word" do
      expect(id.to_s).to eq("EVS 18001 Rakendusjuhised")
    end

    it "round-trips through from_hash" do
      expect(Pubid::Evs::Identifier.from_hash(id.to_hash).to_s)
        .to eq(id.to_s)
    end
  end

  describe "the remaining wave-2 spelling faces" do
    it "parses the spaced version and the dotted amendment year" do
      v = Pubid::Evs.parse("EVS-EN 300220-1 V 1.2.1:2000")
      expect(v.to_s).to eq("EVS-EN 300220-1 V 1.2.1:2000")
      y = Pubid::Evs.parse("EVS-EN ISO 15877-2:2009/A1.2010")
      expect(y.to_s).to eq("EVS-EN ISO 15877-2:2009/A1:2010")
    end
  end
end
