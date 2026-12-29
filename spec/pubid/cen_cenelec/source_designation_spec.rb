# frozen_string_literal: true

require "spec_helper"

# The BSI storefront prints an adopted norm's origin designation in
# parentheses and marks the row "AS": "CEN ISO/TS 15694
# (ISO/TS 15694:2004) AS" (pubid#920). The source repeats the adopted
# document, so the pre-parse normalization folds the tail onto the
# canonical designation ("CEN ISO/TS 15694:2004").
RSpec.describe "CEN/CENELEC catalogue source-designation tail (pubid#920)" do
  subject(:identifier) { Pubid::CenCenelec.parse(input) }

  let(:input) { "CEN ISO/TS 15694 (ISO/TS 15694:2004) AS" }
  let(:canonical) { "CEN ISO/TS 15694:2004" }

  it "parses to the adoption of the source, in canonical spelling" do
    expect(identifier).to be_a(Pubid::CenCenelec::Identifiers::AdoptedEuropeanNorm)
    expect(identifier.publisher.to_s).to eq("CEN")
    expect(identifier.adopted)
      .to be_a(Pubid::Iso::Identifiers::TechnicalSpecification)
    expect(identifier.adopted.number).to eq("15694")
    expect(identifier.adopted.year).to eq("2004")
    expect(identifier.to_s).to eq(canonical)
  end

  it "equals the parse of the canonical spelling" do
    expected = Pubid::CenCenelec.parse(canonical)

    expect(identifier).to eq(expected)
    expect(identifier.to_hash).to eq(expected.to_hash)
    expect(identifier.to_urn).to eq(expected.to_urn)
  end

  it "renders the URNs of the adoption" do
    expect(identifier.to_urn).to eq("urn:cen:cen:iso:ts:15694:2004")
    expect(identifier.to_pubid_urn).to eq(
      "urn:pubid:cencenelec:aen:pub-CEN:adopted-(iso:ts:15694:year-2004)",
    )
  end

  it "round-trips the pubid-scheme URN" do
    urn = identifier.to_pubid_urn

    expect(Pubid.parse_urn(urn).to_hash).to eq(identifier.to_hash)
    expect(Pubid.parse_urn(urn)).to eq(identifier)
  end

  it "round-trips the hash" do
    back = Pubid.from_hash(identifier.to_hash)

    expect(back).to eq(identifier)
    expect(back.to_s).to eq(canonical)
  end

  it "routes through Pubid.parse" do
    expect(Pubid.parse(input))
      .to be_a(Pubid::CenCenelec::Identifiers::AdoptedEuropeanNorm)
    expect(Pubid.parse(input).to_s).to eq(canonical)
  end

  it "leaves a designation without the tail unchanged before the parse" do
    expect(Pubid::CenCenelec::Parser.normalize_input(canonical))
      .to eq(canonical)
  end

  it "does not rewrite an unrelated parenthetical tail" do
    unchanged = "HD 60364-8-82 (AS BS 7671)"

    expect(Pubid::CenCenelec::Parser.normalize_input(unchanged))
      .to eq(unchanged)
  end

  it "keeps a designation that already carries its year" do
    expect(
      Pubid::CenCenelec::Parser.normalize_input(
        "CEN ISO/TS 15694:2004 (ISO/TS 15694:2004) AS",
      ),
    ).to eq(canonical)
  end

  it "drops a source tail that carries no year" do
    expect(
      Pubid::CenCenelec::Parser.normalize_input(
        "CEN ISO/TS 15694 (ISO/TS 15694) AS",
      ),
    ).to eq("CEN ISO/TS 15694")
  end
end
