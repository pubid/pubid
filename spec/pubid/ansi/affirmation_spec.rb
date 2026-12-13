# frozen_string_literal: true

require "spec_helper"

# relaton#45 / pubid-grammar#183: reaffirmation (R<year>) and supersession
# (S<year>) marks on ANSI designations (e.g. ANSI/NISO Z39.88-2004 (R2010)).
RSpec.describe "Pubid::Ansi reaffirmation and supersession marks" do
  it "parses, renders, hashes, and emits URNs for reaffirmed designations" do
    id = Pubid::Ansi.parse("ANSI/NISO Z39.88-2004 (R2010)")
    expect(id.affirmation_kind).to eq("R")
    expect(id.affirmation_year).to eq("2010")
    expect(id.to_s).to eq("ANSI/NISO Z39.88-2004 (R2010)")
    expect(id.to_urn).to eq("urn:ansi-niso:Z39.88:2004:affirm-R2010")
    expect(Pubid.from_hash(id.to_hash).to_s).to eq("ANSI/NISO Z39.88-2004 (R2010)")
    expect(Pubid::PubidUrn.parse(id.to_pubid_urn).to_s)
      .to eq("ANSI/NISO Z39.88-2004 (R2010)")
  end

  it "parses and distinguishes superseded designations as distinct identity" do
    reaffirmed = Pubid::Ansi.parse("ANSI/NISO Z39.89-2003 (R2014)")
    superseded = Pubid::Ansi.parse("ANSI/NISO Z39.89-2003 (S2014)")
    bare = Pubid::Ansi.parse("ANSI/NISO Z39.89-2003")

    expect(superseded.affirmation_kind).to eq("S")
    expect(superseded.affirmation_year).to eq("2014")
    expect(superseded.to_s).to eq("ANSI/NISO Z39.89-2003 (S2014)")
    expect(superseded).not_to eq(reaffirmed)
    expect(superseded).not_to eq(bare)
  end

  it "parses three-publisher reaffirmed designations" do
    id = Pubid::Ansi.parse("ANSI/NISO/LBC Z39.78-2000 (R2018)")
    expect(id.copublishers.map(&:body)).to eq(%w[NISO LBC])
    expect(id.to_s).to eq("ANSI/NISO/LBC Z39.78-2000 (R2018)")
  end
end
