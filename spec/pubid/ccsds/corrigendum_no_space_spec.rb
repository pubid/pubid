# frozen_string_literal: true

RSpec.describe "CCSDS corrigendum without a space after Cor." do
  subject(:identifier) { Pubid::Ccsds.parse(input) }

  let(:input) { "CCSDS 231.0-B-4 Cor.1" }
  let(:canonical) { "CCSDS 231.0-B-4 Cor. 1" }

  it "parses to a corrigendum of the base document, in canonical spelling" do
    expect(identifier).to be_a(Pubid::Ccsds::Identifiers::Corrigendum)
    expect(identifier.to_s).to eq(canonical)
    expect(identifier.base.to_s).to eq("CCSDS 231.0-B-4")
    expect(identifier.number.to_s).to eq("1")
  end

  it "equals the parse of the canonical spelling" do
    expected = Pubid::Ccsds.parse(canonical)

    expect(identifier).to eq(expected)
    expect(identifier.to_hash).to eq(expected.to_hash)
    expect(identifier.to_urn).to eq(expected.to_urn)
  end

  it "routes through Pubid.parse" do
    expect(Pubid.parse(input).to_s).to eq(canonical)
  end

  it "leaves a spaced corrigendum unchanged before the parse" do
    expect(Pubid::Ccsds::Parser.normalize_input(canonical)).to eq(canonical)
  end

  it "does not rewrite Cor. inside another token" do
    expect(Pubid::Ccsds::Parser.normalize_input("CCSDS XCor.1"))
      .to eq("CCSDS XCor.1")
  end
end
