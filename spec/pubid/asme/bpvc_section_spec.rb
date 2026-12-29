# frozen_string_literal: true

require "spec_helper"

# The asme.org store's BPVC subdivision spellings (pubid#916): the verbose
# "Section VIII Div. 1" words and the dash-separated URL spelling both print
# the dotted catalogue designation (ASME BPVC.VIII.1-2023, the docidentifier
# relaton-data-asme records). Parser.normalize_input rewrites both to the
# dotted spell the grammar reads, so one parse lands on the catalogue identity.
RSpec.describe "ASME BPVC subdivision spellings" do
  let(:catalogue) { Pubid::Asme.parse("ASME BPVC.VIII.1-2023") }

  it "reads the store's verbose Section/Div. spelling" do
    identifier = Pubid::Asme.parse("ASME BPVC Section VIII Div. 1:2023")

    expect(identifier.number).to eq("BPVC.VIII.1")
    expect(identifier.year).to eq("2023")
    expect(identifier.to_s).to eq("ASME BPVC.VIII.1-2023")
    expect(identifier.to_urn).to eq("urn:asme:asme:BPVC.VIII.1:2023")
    expect(identifier.to_hash).to eq(catalogue.to_hash)
  end

  it "reads the verbose spelling without a division and without a year" do
    section = Pubid::Asme.parse("ASME BPVC Section XI:2023")
    expect(section.number).to eq("BPVC.XI")
    expect(section.to_s).to eq("ASME BPVC.XI-2023")

    division = Pubid::Asme.parse("ASME BPVC Section VIII Div. 1")
    expect(division.number).to eq("BPVC.VIII.1")
    expect(division.year).to be_nil
    expect(division.to_s).to eq("ASME BPVC.VIII.1")
  end

  it "accepts the Division/Div and comma variants, case-insensitively" do
    [
      "ASME BPVC Section VIII, Division 1:2023",
      "ASME BPVC Section VIII Division 1:2023",
      "ASME BPVC Section VIII Div 1:2023",
      "ASME BPVC SECTION VIII DIV. 1:2023",
    ].each do |input|
      expect(Pubid::Asme.parse(input).to_hash).to eq(catalogue.to_hash)
    end
  end

  it "reads the dash-separated subdivision spelling as the same identity" do
    identifier = Pubid::Asme.parse("ASME BPVC-VIII-1:2023")

    expect(identifier.number).to eq("BPVC.VIII.1")
    expect(identifier.year).to eq("2023")
    expect(identifier.to_s).to eq("ASME BPVC.VIII.1-2023")
    expect(identifier.to_hash).to eq(catalogue.to_hash)
  end

  it "reads the mixed dot/dash subdivision spelling as the same identity" do
    identifier = Pubid::Asme.parse("ASME BPVC.VIII-1:2023")

    expect(identifier.number).to eq("BPVC.VIII.1")
    expect(identifier.to_s).to eq("ASME BPVC.VIII.1-2023")
  end

  it "renders as a fixed point" do
    identifier = Pubid::Asme.parse("ASME BPVC Section VIII Div. 1:2023")

    expect(Pubid::Asme.parse(identifier.to_s).to_hash).to eq(identifier.to_hash)
  end

  it "leaves a dash after the section, not a division, alone" do
    identifier = Pubid::Asme.parse("ASME BPVC.I-2021")

    expect(identifier.number).to eq("BPVC.I")
    expect(identifier.year).to eq("2021")
    expect(identifier.to_s).to eq("ASME BPVC.I-2021")
  end

  it "leaves the dash-spelled code-case binder alone" do
    identifier = Pubid::Asme.parse("ASME BPVC-CC-BPV-2019")

    expect(identifier.number).to eq("BPVC-CC-BPV")
    expect(identifier.to_s).to eq("ASME BPVC-CC-BPV-2019")
  end
end
