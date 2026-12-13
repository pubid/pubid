# frozen_string_literal: true

require "spec_helper"

# The stage iteration (pubid#827): the typed bindings capture the digit of
# "CD2 123" / "123.2" on its own, and the builder cast used to raise on the
# key ("Unknown type: stage_iteration"). The model holds it as a
# Components::Iteration and every surface renders it after the number (".2").
RSpec.describe "IDF stage iteration" do
  it "parses the iteration after the number" do
    id = Pubid::Idf.parse("IDF 123.2:2010")

    expect(id.stage_iteration.number).to eq("2")
    expect(id.to_s).to eq("IDF 123.2:2010")
  end

  it "moves a stage-token iteration after the number" do
    expect(Pubid::Idf.parse("IDF CD2 123:2010").to_s).to eq("IDF/CD 123.2:2010")
  end

  it "carries the iteration on a part-bearing number" do
    expect(Pubid::Idf.parse("IDF 148-1.2:2008").to_s).to eq("IDF 148-1.2:2008")
  end

  it "serializes the iteration and rebuilds the same document" do
    id = Pubid::Idf.parse("IDF 123.2:2010")

    expect(id.to_hash["stage_iteration"]).to eq("2")
    rebuilt = Pubid::Idf::Identifier.from_hash(id.to_hash)
    expect(rebuilt.to_hash).to eq(id.to_hash)
    expect(rebuilt.to_s).to eq(id.to_s)
    expect(rebuilt.stage_iteration.number).to eq("2")
  end

  it "keeps two iterations of one number apart in the URNs" do
    plain = Pubid::Idf.parse("IDF 123:2010")
    iterated = Pubid::Idf.parse("IDF 123.2:2010")

    expect(iterated.to_urn).to eq("urn:idf:123:2010:iter-2:")
    expect(iterated.to_urn).not_to eq(plain.to_urn)
    expect(iterated.to_pubid_urn).to include(":iter-2")
  end
end
