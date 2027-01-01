# frozen_string_literal: true

require "spec_helper"

# The asme.org catalogue's stuck-space designation (relaton-data-asme#1): the
# STP-NU product's FullDesignator prints "STP- NU-015" where the printed
# designation is "STP-NU-015". `Parser.normalize_input` folds the space, the
# same normalising seam as the BPVC subdivision spellings (pubid#916); the
# grammar itself still refuses the stray-space print.
RSpec.describe "ASME catalogue stuck-space designations" do
  let(:catalogue) { Pubid::Asme.parse("ASME STP-NU-015-2008") }

  it "reads the catalogue's STP- NU-015 spacing as STP-NU-015" do
    id = Pubid::Asme.parse("ASME STP- NU-015-2008")

    expect(id.number).to eq("STP-NU-015")
    expect(id.year).to eq("2008")
    expect(id.to_s).to eq("ASME STP-NU-015-2008")
    expect(id.to_hash).to eq(catalogue.to_hash)
    expect(id.to_urn).to eq(catalogue.to_urn)
  end

  it "folds only a space right after the leading code's dash" do
    expect(Pubid::Asme::Parser.normalize_input("ASME STP- NU-015-2008"))
      .to eq("ASME STP-NU-015-2008")

    [
      "ASME STP-PT-096-1 - 2024",
      "ASME B18-6-3:2003",
      "ASME BTH -1:2014",
      "ASME RA-Sc:2007(Addenda to RA-S:2002)",
    ].each do |id|
      expect(Pubid::Asme::Parser.normalize_input(id)).to eq(id)
    end
  end

  it "renders as a fixed point" do
    id = Pubid::Asme.parse("ASME STP- NU-015-2008")

    expect(Pubid::Asme.parse(id.to_s).to_hash).to eq(id.to_hash)
    expect(Pubid::Asme::Identifier.from_hash(id.to_hash).to_hash).to eq(id.to_hash)
  end
end
