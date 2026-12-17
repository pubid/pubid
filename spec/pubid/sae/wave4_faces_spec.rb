# frozen_string_literal: true

require "spec_helper"

# The wave-4 relaton-data-sae#5 faces: the legacy and project families the
# SAE DOI suffixes print without a separator (CRB, DMG, EQB, GEB, HEB,
# EDIB, EMCB, RB, RS, SYSB, TB, STD, TASTD, TAHB, SAE, IA, ICS, CS, CTI,
# SMSOLUTIONS), the joint families whose printed form keeps its punctuation
# (ISO/SAE, IEEE/SAEAS, IEEEEIA, I/S, HRCS-PRP, IAASS-SSI, SS_V2X), the old
# EIA/GEIA alphanumeric designations, the month-first edition dates
# (CS1939_012011 -> 2011-01), the quarter/version marks (J1939DA_4Q2012,
# J2534-1_5_00), the dot suffix (ISO/SAE21434.D1), the alphanumeric tail
# (J3097Z26) and the legacy Z26 standard.
RSpec.describe "SAE wave-4 faces" do
  def parse(str)
    Pubid::Sae.parse(str)
  end

  def read(id, attr)
    case attr
    when :year, :month then id.date&.public_send(attr)
    when :type then id.type.to_s
    else id.public_send(attr)
    end
  end

  REPRESENTATIVE = {
    "SAE CRB1" => ["SAE CRB1", { type: "CRB", number: "1" }],
    "SAE EQB1" => ["SAE EQB1", { type: "EQB", number: "1" }],
    "SAE HEB1A" => ["SAE HEB1A", { type: "HEB", number: "1", revision: "A" }],
    "SAE EMCB1_1" => ["SAE EMCB1-1", { type: "EMCB", number: "1-1" }],
    "SAE RS274D" => ["SAE RS274D", { type: "RS", number: "274", revision: "D" }],
    "SAE TB0003A" => ["SAE TB0003A", { type: "TB", number: "0003", revision: "A" }],
    "SAE STD0016" => ["SAE STD0016", { type: "STD", number: "0016" }],
    "SAE TAHB0007_1" => ["SAE TAHB0007-1", { type: "TAHB", number: "0007-1" }],
    "SAE TAHB0007_1A" => ["SAE TAHB0007-1A", { type: "TAHB", number: "0007-1", revision: "A" }],
    "SAE SAE1001" => ["SAE SAE1001", { type: "SAE", number: "1001" }],
    "SAE SAE9990/1" => ["SAE SAE9990/1", { type: "SAE", number: "9990", part: "1" }],
    "SAE SAE8477_202611" => ["SAE SAE8477_202611", { type: "SAE", number: "8477", year: 2026, month: 11 }],
    "SAE SMSOLUTIONS0123" => ["SAE SMSOLUTIONS0123", { type: "SMSOLUTIONS", number: "0123" }],
    "SAE ICS1000_200409" => ["SAE ICS1000_200409", { type: "ICS", number: "1000", year: 2004, month: 9 }],
    "SAE CS1939_012011" => ["SAE CS1939_201101", { type: "CS", number: "1939", year: 2011, month: 1 }],
    "SAE CS2629_102010" => ["SAE CS2629_201010", { type: "CS", number: "2629", year: 2010, month: 10 }],
    "SAE CTI45011_202611" => ["SAE CTI45011_202611", { type: "CTI", number: "45011", year: 2026, month: 11 }],
    "SAE EIAAB3D" => ["SAE EIA-AB3D", { type: "EIA", number: "AB3D" }],
    "SAE EIACALS" => ["SAE EIA-CALS", { type: "EIA", number: "CALS" }],
    "SAE EIARS431" => ["SAE EIA-RS431", { type: "EIA", number: "RS431" }],
    "SAE GEIAGEB0002" => ["SAE GEIA-GEB0002", { type: "GEIA", number: "GEB0002" }],
    "SAE J1939DA_4Q2012" => ["SAE J1939DA_4Q2012", { type: "J", number: "1939DA_4Q2012" }],
    "SAE J2012DA_012013" => ["SAE J2012DA_201301", { type: "J", number: "2012DA", year: 2013, month: 1 }],
    "SAE J2059ZIP_022013" => ["SAE J2059ZIP_201302", { type: "J", number: "2059ZIP", year: 2013, month: 2 }],
    "SAE J2534-1_5_00" => ["SAE J2534-1_5_00", { type: "J", number: "2534-1_5_00" }],
    "SAE J2534-2/10_5_00" => ["SAE J2534-2/10_5_00", { type: "J", number: "2534-2/10_5_00" }],
    "SAE J2534-5_4_00" => ["SAE J2534-5_4_00", { type: "J", number: "2534-5_4_00" }],
    "SAE J3097Z26_201905" => ["SAE J3097Z26_201905", { type: "J", number: "3097Z26", year: 2019, month: 5 }],
    "SAE ISO/SAE21434" => ["SAE ISO/SAE21434", { type: "ISO/SAE", number: "21434" }],
    "SAE ISO/SAE21434.D1" => ["SAE ISO/SAE21434.D1", { type: "ISO/SAE", number: "21434.D1" }],
    "SAE IEEE/SAEAS6675" => ["SAE IEEE/SAEAS6675", { type: "IEEE/SAEAS", number: "6675" }],
    "SAE IEEEEIA12207_0" => ["SAE IEEEEIA12207-0", { type: "IEEEEIA", number: "12207-0" }],
    "SAE I/S12906" => ["SAE I/S12906", { type: "I/S", number: "12906" }],
    "SAE HRCS-PRP0001" => ["SAE HRCS-PRP0001", { type: "HRCS-PRP", number: "0001" }],
    "SAE IAASS-SSI-1700" => ["SAE IAASS-SSI-1700", { type: "IAASS-SSI", number: "1700" }],
    "SAE SS_V2X_001" => ["SAE SS_V2X_001", { type: "SS_V2X", number: "001" }],
    "SAE IA9137_DEDE" => ["SAE IA9137_DEDE", { type: "IA", number: "9137_DEDE" }],
    "SAE Z26.1/96" => ["SAE Z26.1/96", { type: "Z", number: "26.1", part: "96" }],
  }.freeze

  REPRESENTATIVE.each do |input, (rendered, attrs)|
    context input do
      let(:id) { parse(input) }

      it "renders #{rendered}" do
        expect(id.to_s).to eq(rendered)
      end

      it "re-parses its own rendering to an equal identifier" do
        expect(parse(id.to_s)).to eq(id)
      end

      attrs.each do |attr, value|
        it "has #{attr} #{value.inspect}" do
          expect(read(id, attr)).to eq(value)
        end
      end

      it "round-trips through to_hash/from_hash" do
        back = Pubid::Sae::Identifier.from_hash(id.to_hash)
        expect(back).to eq(id)
        expect(back.to_hash).to eq(id.to_hash)
      end

      it "round-trips through the URN" do
        expect(Pubid::Sae::UrnParser.parse(id.to_urn)).to eq(id)
      end
    end
  end

  # Every residual of the relaton-data-sae#5 tracker must parse, render a
  # canonical that re-parses to the same hash, and round-trip its URN.
  RESIDUAL_ROWS = [
    "SAE CRB1",
    "SAE CRB2",
    "SAE CS1939_012011",
    "SAE CS1939_022010",
    "SAE CS1939_022011",
    "SAE CS1939_032012",
    "SAE CS1939_042010",
    "SAE CS1939_042011",
    "SAE CS1939_042012",
    "SAE CS2629_102010",
    "SAE CTI45011_202611",
    "SAE CTI45012_202611",
    "SAE CTI45013_202611",
    "SAE CTI45014_202610",
    "SAE CTI4501_202611",
    "SAE DMG1",
    "SAE DMG2",
    "SAE EDIB1B",
    "SAE EIAAB3D",
    "SAE EIACALS",
    "SAE EIAEDIF1",
    "SAE EIAEDIF2",
    "SAE EIAEDIFAG1",
    "SAE EIAEP12A",
    "SAE EIAEP2F",
    "SAE EIAQAB7",
    "SAE EIARS431",
    "SAE EMCB1_1",
    "SAE EQB1",
    "SAE EQB2",
    "SAE EQB3",
    "SAE EQB4",
    "SAE GEB1",
    "SAE GEIAGEB0002",
    "SAE GEIASE0001",
    "SAE HEB1A",
    "SAE HEB1B",
    "SAE HEB1C",
    "SAE HEB1D",
    "SAE HRCS-PRP0001",
    "SAE I/S12906",
    "SAE IA9137",
    "SAE IA9137_DEDE",
    "SAE IA9137_ESES",
    "SAE IA9137_FRFR",
    "SAE IA9137_ITIT",
    "SAE IA9137_JA",
    "SAE IA9137_KOKR",
    "SAE IA9137_ZHCN",
    "SAE IAASS-SSI-1700",
    "SAE ICS1000_200409",
    "SAE ICS1000_201205",
    "SAE IEEE/SAEAS6675",
    "SAE IEEEEIA12207_0",
    "SAE IEEEEIA12207_1",
    "SAE IEEEEIA12207_2",
    "SAE ISO/SAE21434.D1",
    "SAE ISO/SAE21434",
    "SAE J1939DA_4Q2012",
    "SAE J2012DA_012013",
    "SAE J2059ZIP_022013",
    "SAE J2534-1_5_00",
    "SAE J2534-2/10_5_00",
    "SAE J2534-2/11_5_00",
    "SAE J2534-2/13_5_00",
    "SAE J2534-2/15_5_00",
    "SAE J2534-2/16_5_00",
    "SAE J2534-2/17_5_00",
    "SAE J2534-2/18_5_00",
    "SAE J2534-2/1_5_00",
    "SAE J2534-2/2_5_00",
    "SAE J2534-2/3_5_00",
    "SAE J2534-2/4_5_00",
    "SAE J2534-2/5_5_00",
    "SAE J2534-2/6_5_00",
    "SAE J2534-2/7_5_00",
    "SAE J2534-2/8_5_00",
    "SAE J2534-2/9_5_00",
    "SAE J2534-2/BA_5_00",
    "SAE J2534-2/RE_5_00",
    "SAE J2534-5_4_00",
    "SAE J2534-5_5_00",
    "SAE J3097Z26_201905",
    "SAE J3097Z26_202509",
    "SAE J3097Z26_202604",
    "SAE RB4A",
    "SAE RB9",
    "SAE RS274D",
    "SAE SAE1001",
    "SAE SAE1002",
    "SAE SAE1007",
    "SAE SAE1007A",
    "SAE SAE1008",
    "SAE SAE1008A",
    "SAE SAE1010",
    "SAE SAE1010A",
    "SAE SAE1025",
    "SAE SAE1026",
    "SAE SAE6857",
    "SAE SAE6906",
    "SAE SAE6906A",
    "SAE SAE8477_202611",
    "SAE SAE8579",
    "SAE SAE9990/1",
    "SAE SAE9990/2",
    "SAE SAE9990",
    "SAE SMSOLUTIONS0123",
    "SAE SS_V2X_001",
    "SAE STD0016",
    "SAE STD0016A",
    "SAE SYSB1",
    "SAE TAHB0007_1",
    "SAE TAHB0007_1A",
    "SAE TAHB0009",
    "SAE TAHB0009A",
    "SAE TASTD0017",
    "SAE TASTD0017A",
    "SAE TB0003",
    "SAE TB0003A",
    "SAE Z26.1/96"
  ].freeze

  it "reads every residual tracker row" do
    RESIDUAL_ROWS.each do |input|
      id = parse(input)
      expect(parse(id.to_s).to_hash).to eq(id.to_hash), input
      expect(Pubid::Sae::UrnParser.parse(id.to_urn)).to eq(id), input
    end
  end
end
