# frozen_string_literal: true

require "spec_helper"

# A storefront qualifier printed BEFORE the year ("ASME NC (Code Cases)-2021
# Supp1") is swallowed by the grammar's number; the builder splits the
# parenthesized group out so the spelling normalizes in one parse (pubid#955).
RSpec.describe "ASME number qualifier" do
  it "splits a parenthesized qualifier out of the number in one parse" do
    identifier = Pubid::Asme.parse("ASME NC (Code Cases)-2021 Supp1")
    expect(identifier.number).to eq("NC")
    expect(identifier.qualifier).to eq("CODE CASES")
    expect(identifier.addendum).to eq("Supp1")
    expect(identifier.year).to eq("2021")
    expect(identifier.to_s).to eq("ASME NC-2021 (CODE CASES) Supp1")
    expect(identifier.to_urn).to eq("urn:asme:asme:NC:2021")
  end

  it "renders the split form as a fixed point" do
    identifier = Pubid::Asme.parse("ASME NC (Code Cases)-2021 Supp2")
    expect(identifier.to_s).to eq("ASME NC-2021 (CODE CASES) Supp2")
    expect(Pubid::Asme.parse(identifier.to_s).to_hash).to eq(identifier.to_hash)
  end

  it "keeps the storefront qualifier where the grammar captures it" do
    identifier = Pubid::Asme.parse("ASME 10:2025 (Digital)")
    expect(identifier.number).to eq("10")
    expect(identifier.qualifier).to eq("Digital")
    expect(identifier.to_s).to eq("ASME 10-2025 (Digital)")
  end

  it "leaves a number without a parenthesized group alone" do
    identifier = Pubid::Asme.parse("ASME B18.3-2012")
    expect(identifier.number).to eq("B18.3")
    expect(identifier.qualifier).to be_nil
  end
end
