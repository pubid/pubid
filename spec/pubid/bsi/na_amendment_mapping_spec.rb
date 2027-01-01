# frozen_string_literal: true

require "spec_helper"

# pubid#1009 — the catalogue's amendment-mapping national annex prints the
# adopted EN token glued to its number
# (`NA+A1:2014 to BS EN1991-1-7:2006+A1:2014`, and the later `BSEN1991`
# print). The preparse fold re-spaces `BS[ ]EN<digit>` to `BS EN <digit>`;
# the canonical form is the grammar's `NationalAnnex` over the consolidated EN.
RSpec.describe "Pubid::Bsi national annex to an amended EN (pubid#1009)" do
  let(:printed) { "NA+A1:2014 to BS EN1991-1-7:2006+A1:2014" }
  let(:canonical) { "NA+A1:2014 to BS EN 1991-1-7:2006+A1:2014" }

  def parse(string)
    Pubid::Bsi::Identifier.parse(string)
  end

  it "parses the glued catalogue print onto the canonical national annex" do
    identifier = parse(printed)

    expect(identifier).to be_a(Pubid::Bsi::Identifiers::NationalAnnex)
    expect(identifier.to_s).to eq(canonical)
  end

  it "round-trips through to_hash and from_hash" do
    identifier = parse(printed)
    expect(Pubid::Bsi::Identifier.from_hash(identifier.to_hash).to_hash).to eq(identifier.to_hash)
  end

  it "gives the glued and spaced forms the same identity" do
    expect(parse(printed).to_hash).to eq(parse(canonical).to_hash)
  end

  it "reads a glued plain adopted standard too" do
    expect(parse("BS EN1991-1-7:2006+A1:2014").to_s).to eq("BS EN 1991-1-7:2006+A1:2014")
  end

  # The catalogue later prints the same row with `BS` and `EN` glued as well
  # (`NA+A1:2014 to BSEN1991-1-7:2006+A1:2014`): the fold re-spaces that print
  # onto the same canonical form and gives it the same identity.
  it "reads the BSEN-glued print onto the same canonical national annex" do
    bsen = "NA+A1:2014 to BSEN1991-1-7:2006+A1:2014"

    expect(parse(bsen)).to be_a(Pubid::Bsi::Identifiers::NationalAnnex)
    expect(parse(bsen).to_s).to eq(canonical)
    expect(parse(bsen).to_hash).to eq(parse(canonical).to_hash)
  end

  it "reads a BSEN-glued plain adopted standard too" do
    expect(parse("BSEN1991-1-7:2006+A1:2014").to_s).to eq("BS EN 1991-1-7:2006+A1:2014")
  end

  it "leaves the spaced adopted standard unchanged" do
    expect(parse(canonical).to_s).to eq(canonical)
  end
end
