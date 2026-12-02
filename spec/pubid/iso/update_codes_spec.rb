# frozen_string_literal: true

require "spec_helper"

# Verifies the `data/iso/update_codes.yaml` regex normalizations applied
# by `Pubid::Iso.parse` (via `Pubid::Iso::Normalizer.apply`).
#
# `DIS` and `FDIS` are typed-stages of the IS class only — for TR/TS/PAS/ISP
# they have dedicated `D<type>` / `FD<type>` typed-stage abbrs (e.g. `DTR`,
# `FDPAS`, `DISP`). The long forms `DIS TR`, `FDIS PAS`, `DIS ISP` are
# rewritten to those canonical short forms before parsing. Likewise for
# supplement-position long forms (`DIS Cor` → `DCOR`, `DIS Suppl` → `DSuppl`,
# `DIS Add` → `DAD`, etc.).
RSpec.describe "ISO update_codes normalizations" do
  shared_examples "normalizes to" do |original, canonical|
    it "rewrites #{original.inspect} → #{canonical.inspect}" do
      expect(Pubid::Iso.parse(original).to_s).to eq(canonical)
    end
  end

  describe "DIS|FDIS <type> long forms" do
    include_examples "normalizes to", "ISO/IEC DIS ISP 12060-6", "ISO/IEC DISP 12060-6"
    include_examples "normalizes to", "ISO/IEC FDIS ISP 12060-6", "ISO/IEC FDISP 12060-6"
    include_examples "normalizes to", "ISO/IEC DIS TR 14143-5", "ISO/IEC DTR 14143-5"
    include_examples "normalizes to", "ISO/IEC DIS PAS 1", "ISO/IEC DPAS 1"
    include_examples "normalizes to", "ISO/IEC FDIS PAS 1", "ISO/IEC FDPAS 1"
    include_examples "normalizes to", "ISO/IEC DIS TS 5008", "ISO/IEC DTS 5008"
  end

  describe "DIS|FDIS <supplement-type> long forms" do
    include_examples "normalizes to", "ISO 8327:1987/DIS Add 2", "ISO 8327:1987/DAD 2"
    include_examples "normalizes to",
                     "ISO/IEC Guide 98:1993/DIS Suppl 1.2",
                     "ISO/IEC Guide 98:1993/DSuppl 1.2"
    include_examples "normalizes to",
                     "ISO/IEC 19757-2:2003/Amd 1:2006/DIS Cor 1",
                     "ISO/IEC 19757-2:2003/AMD 1:2006/DCOR 1"
  end

  # ISO's open data writes `-_` where a part number is not assigned yet
  # (record 95616: "ISO/NP TS 6041-_", title "… Part _: _No part").
  # The placeholder carries no identity, so it is dropped and the part
  # stays nil (relaton/relaton-data-iso#43).
  describe "unassigned-part placeholder `-_`" do
    it_behaves_like "normalizes to", "ISO/NP TS 6041-_", "ISO/NP TS 6041"
    it_behaves_like "normalizes to", "ISO/NP 6041-_", "ISO/NP 6041"
    it_behaves_like "normalizes to", "ISO 1234-_:2020", "ISO 1234:2020"
    it_behaves_like "normalizes to", "ISO 1234-_/Amd 1", "ISO 1234/Amd 1"
    it_behaves_like "normalizes to", "ISO 1234-_(E)", "ISO 1234(E)"

    it "leaves the part nil and keeps the typed stage" do
      id = Pubid::Iso.parse("ISO/NP TS 6041-_")
      expect(id.number.to_s).to eq("6041")
      expect(id.part).to be_nil
      expect(id).to eq(Pubid::Iso.parse("ISO/NP TS 6041"))
    end

    it "serializes like the bare form (the index row shape)" do
      expect(Pubid::Iso.parse("ISO/NP TS 6041-_").to_hash)
        .to eq(Pubid::Iso.parse("ISO/NP TS 6041").to_hash)
    end

    # Only a stage IEC cannot read reaches ISO through `Pubid.parse`; a bare
    # `ISO 6041-_` routes to IEC, which keeps `_` as the part (see
    # lib/pubid/iso/CLAUDE.md).
    it "parses the reported NP form through prefix routing" do
      expect(Pubid.parse("ISO/NP TS 6041-_").to_s).to eq("ISO/NP TS 6041")
    end

    it "does not touch a real part" do
      expect(Pubid::Iso.parse("ISO 1234-1").part).to eq("1")
    end
  end

  # relaton parses through the class method (`Relaton::Iso::DataParser#pubid`,
  # `Relaton::Iso::Docidentifier#content=`), so it must run the same
  # normalizer as the module method (relaton/relaton-data-iso#49).
  describe "Pubid::Iso::Identifier.parse" do
    [
      "ISO/NP TS 6041-_",
      "ИСО 3858",
      "Руководства ИСО 2",
      "ISO 8327:1987/DAD 2",
      "ISO/IEC DIS TR 14143-5",
    ].each do |input|
      it "gives the module result for #{input.inspect}" do
        expected = Pubid::Iso.parse(input)
        actual = Pubid::Iso::Identifier.parse(input)
        expect(actual).to eq(expected)
        expect(actual.to_s).to eq(expected.to_s)
      end
    end

    it "drops the unassigned-part placeholder" do
      expect(Pubid::Iso::Identifier.parse("ISO/NP TS 6041-_").to_s)
        .to eq("ISO/NP TS 6041")
    end

    it "passes the format keyword through" do
      id = Pubid::Iso.parse("ISO 9001:2015")
      expect(Pubid::Iso::Identifier.parse(id.to_urn, format: :urn).to_s)
        .to eq(Pubid::Iso.parse(id.to_urn, format: :urn).to_s)
      expect(Pubid::Iso::Identifier.parse(id.to_mr_string, format: :mr_string))
        .to eq(Pubid::Iso.parse(id.to_mr_string, format: :mr_string))
    end
  end

  describe "negatives — must NOT be rewritten" do
    # FDIS Suppl is itself a canonical typed-stage abbr (in TYPED_STAGES_SUPPLEMENTS)
    # and gets rendered as the short form FDSuppl by the renderer, not by update_codes.
    it "leaves canonical short forms untouched" do
      expect(Pubid::Iso.parse("ISO/IEC ISP 12060-6").to_s).to eq("ISO/IEC ISP 12060-6")
      expect(Pubid::Iso.parse("ISO/IEC WD ISP 11182-3").to_s).to eq("ISO/IEC WD ISP 11182-3")
      expect(Pubid::Iso.parse("ISO 9000/Amd 1").to_s).to eq("ISO 9000/Amd 1")
    end
  end
end
