# frozen_string_literal: true

require "spec_helper"

# pubid#954: a historical dash edition ("-N") must not render glued to the
# report number when an update component is also present.
#
# The grammar reads "NBS TN 7C-1" as the report number "7C-1" (a TN number
# with a dash sub-number), not as number "7C" plus an edition. So the
# identifier parsed from "NBS TN 7C/Upd89-1" (number 7, part C, edition
# "-1", update 89) used to render as "NBS TN 7C-1/Upd89", whose re-parse
# yielded a different hash (number "7C-1", no part, no edition) — breaking
# the render/parse closure. The grammar reads the "-N" after the update
# ("/Upd89-1"), so that is the canonical spelling the renderer emits.
RSpec.describe "NIST dash edition with update render/parse closure" do
  describe "the mutated TN designation (pubid#954)" do
    let(:parsed) { Pubid::Nist.parse("NBS TN 7C/Upd89-1") }

    it "parses the edition out of the trailing -1" do
      expect(parsed.number).to eq("7")
      expect(parsed.part.value).to eq("C")
      expect(parsed.edition.type).to eq("-")
      expect(parsed.edition.id).to eq("1")
      expect(parsed.update_component.number).to eq("89")
    end

    it "renders the canonical spelling with the edition after the update" do
      expect(parsed.to_s).to eq("NBS TN 7C/Upd89-1")
    end

    it "is a fixed point: re-parsing the render yields the same hash" do
      reparsed = Pubid::Nist.parse(parsed.to_s)
      expect(reparsed.to_hash).to eq(parsed.to_hash)
      expect(reparsed.to_s).to eq(parsed.to_s)
    end

    it "keeps the old gluing spelling a distinct document (7C-1 number)" do
      mutated = Pubid::Nist.parse("NBS TN 7C-1/Upd89")
      expect(mutated.number).to eq("7C-1")
      expect(mutated.edition).to be_nil
      expect(mutated.to_hash).not_to eq(parsed.to_hash)
      expect(mutated.to_s).to eq("NBS TN 7C-1/Upd89")
    end

    it "round-trips through from_hash with the same render" do
      restored = Pubid::Nist::Identifier.from_hash(parsed.to_hash)
      expect(restored.to_hash).to eq(parsed.to_hash)
      expect(restored.to_s).to eq("NBS TN 7C/Upd89-1")
    end
  end

  describe "closure across series with a dash edition and an update" do
    [
      "NBS TN 7C/Upd89-1",
      "NBS TN 7/Upd89-1",
      "NBS TN 7C/Upd89-2",
      "NIST SP 800-63/Upd89-1",
      "NBS CIRC 25/Upd89-1",
      "NIST IR 4743/Upd89-1",
    ].each do |input|
      it "#{input.inspect} renders to itself and re-parses to the same hash" do
        id = Pubid::Nist.parse(input)
        expect(id.edition.type).to eq("-")
        expect(id.to_s).to eq(input)
        expect(Pubid::Nist.parse(id.to_s).to_hash).to eq(id.to_hash)
      end
    end
  end

  describe "unchanged neighbours" do
    it "keeps a dash number without an update whole (7C-1 is a number)" do
      id = Pubid::Nist.parse("NBS TN 7C-1")
      expect(id.number).to eq("7C-1")
      expect(id.edition).to be_nil
      expect(id.to_s).to eq("NBS TN 7C-1")
    end

    it "keeps a dash edition behind a part letter before any update" do
      id = Pubid::Nist.parse("NIST SP 800-63A-4")
      expect(id.edition.type).to eq("-")
      expect(id.to_s).to eq("NIST SP 800-63A-4")
      expect(Pubid::Nist.parse(id.to_s).to_hash).to eq(id.to_hash)
    end

    it "keeps a revision edition before the update as before" do
      id = Pubid::Nist.parse("NIST SP 800-53r4/Upd3-2015")
      expect(id.edition.type).to eq("r")
      expect(id.to_s).to eq("NIST SP 800-53r4/Upd3-2015")
      expect(Pubid::Nist.parse(id.to_s).to_hash).to eq(id.to_hash)
    end

    it "keeps a month-year historical edition before the update" do
      id = Pubid::Nist.parse("NBS CIRC 15-April1909/Upd1")
      expect(id.to_s).to eq("NBS CIRC 15-April1909/Upd1")
      expect(Pubid::Nist.parse(id.to_s).to_hash).to eq(id.to_hash)
    end
  end
end
