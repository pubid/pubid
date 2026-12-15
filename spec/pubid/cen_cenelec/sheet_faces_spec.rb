# frozen_string_literal: true

require "spec_helper"

# The wave-2 EVS/CEN faces (pubid-grammar feat/cen-evs-v-faces, merged as
# #190): the sheet range ("kuni" / "to"), the IEC sheet on an EN adoption,
# the slash-run bundle, and the fixed ED / ed. edition serialization.
RSpec.describe "CEN/CENELEC wave-2 faces" do
  describe "the sheet range" do
    let(:range) { Pubid::CenCenelec.parse("EN 60684-3-100 kuni 105:2002") }

    it "builds a SheetRange" do
      expect(range).to be_a(Pubid::CenCenelec::Identifiers::SheetRange)
    end

    it "carries the range and its printed separator" do
      expect(range.range_sep).to eq("kuni")
      expect(range.range_end).to eq("105")
      expect(range.number).to eq("60684")
      expect(range.part).to eq("3-100")
    end

    it "renders the printed face" do
      expect(range.to_s).to eq("EN 60684-3-100 kuni 105:2002")
    end

    it "keeps the English separator" do
      other = Pubid::CenCenelec.parse("EN 60684-3-340 to 342:2004")
      expect(other.range_sep).to eq("to")
      expect(other.to_s).to eq("EN 60684-3-340 to 342:2004")
    end

    it "is distinct from the plain single-sheet standard" do
      plain = Pubid::CenCenelec.parse("EN 60684-3-100:2002")
      expect(range).not_to eq(plain)
    end

    it "round-trips through from_hash" do
      expect(Pubid::CenCenelec::Identifier.from_hash(range.to_hash).to_s)
        .to eq(range.to_s)
    end
  end

  describe "the IEC sheet on an EN adoption" do
    let(:sheet) { Pubid::CenCenelec.parse("EN 60695-2-1/0:2001") }

    it "builds a SheetIdentifier" do
      expect(sheet).to be_a(Pubid::CenCenelec::Identifiers::SheetIdentifier)
    end

    it "carries the sheet ordinal" do
      expect(sheet.sheet_number).to eq("0")
      expect(sheet.number).to eq("60695")
      expect(sheet.part).to eq("2-1")
    end

    it "renders the slash face" do
      expect(sheet.to_s).to eq("EN 60695-2-1/0:2001")
    end

    it "round-trips through from_hash" do
      expect(Pubid::CenCenelec::Identifier.from_hash(sheet.to_hash).to_s)
        .to eq(sheet.to_s)
    end
  end

  describe "the slash-run bundle" do
    let(:bundle) { Pubid::CenCenelec.parse("EN 116205/116206/116204:2005") }

    it "builds a BundledIdentifier" do
      expect(bundle).to be_a(Pubid::CenCenelec::Identifiers::BundledIdentifier)
    end

    it "carries the trailing numbers in printed order" do
      expect(bundle.number).to eq("116205")
      expect(bundle.bundle_numbers).to eq(%w[116206 116204])
    end

    it "renders the slash run" do
      expect(bundle.to_s).to eq("EN 116205/116206/116204:2005")
    end

    it "round-trips through from_hash" do
      expect(Pubid::CenCenelec::Identifier.from_hash(bundle.to_hash).to_s)
        .to eq(bundle.to_s)
    end
  end

  describe "the ETSI version witness on the EN adoption" do
    # The printed faces normalize onto the canonical colon year
    # ("V3.0.0.2004" -> "V3.0.0:2004", "V1.1.3 2005" -> "V1.1.3:2005").
    [
      ["EN 300220-1 V 1.2.1:2000", "EN 300220-1 V 1.2.1:2000"],
      ["EN 300 175-3 V1.4:2004", "EN 300 175-3 V1.4:2004"],
      ["EN 300 019-2-5 V3.0.0.2004", "EN 300 019-2-5 V3.0.0:2004"],
      ["EN 300 359-6 V.4.1:2003", "EN 300 359-6 V.4.1:2003"],
      ["EN 301 682 V1.1.2:2:2004", "EN 301 682 V1.1.2:2:2004"],
      ["EN 301 276-2 V1.1.3 2005", "EN 301 276-2 V1.1.3:2005"],
      ["EN 60454-3-12 V1:2006", "EN 60454-3-12 V1:2006"],
    ].each do |face, canonical|
      it "parses #{face} to #{canonical}" do
        id = Pubid::CenCenelec.parse(face)
        expect(id).to be_a(Pubid::CenCenelec::Identifiers::EuropeanNorm)
        expect(id.to_s).to eq(canonical)
      end
    end

    it "keeps the adopted designation clean of the V tail" do
      id = Pubid::CenCenelec.parse("EN ISO 10993-4 V2:2017")
      expect(id.adopted.to_s).to eq("ISO 10993-4")
      expect(id.version.strip).to eq("V2")
    end
  end

  describe "the edition serialization" do
    it "serializes the ED face without raising" do
      id = Pubid::CenCenelec.parse("EN 196-3:2005 ED2")
      expect(id.edition).to be_a(Pubid::Components::Edition)
      expect(id.edition.number).to eq("2")
      expect(id.to_s).to eq("EN 196-3:2005 ED2")
      expect(id.to_hash).to include("edition" => "2")
    end

    it "round-trips the dotted ed. face canonically" do
      id = Pubid::CenCenelec.parse("EN 300 092-5 ed.1.2.4:2005")
      expect(id.edition.number).to eq("1.2.4")
      expect(id.to_s).to eq("EN 300 092-5:2005 ED1.2.4")
      expect(Pubid::CenCenelec.parse(id.to_s).to_s).to eq(id.to_s)
    end
  end
end
