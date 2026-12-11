# frozen_string_literal: true

require "spec_helper"

# The compound-number intermediates and the historical month+year edition
# are parse-side state only; the stored/rendered surfaces never carried
# them, so parse != from_hash for the affected faces while the hashes
# agreed (the corpus Law 1b class, relaton#803 — NBS CIRC 15-April1909).
RSpec.describe "NIST compound intermediates and the month-year edition round trip" do
  {
    # first_number is a builder intermediate: number carries the composed value
    "NBS CIRC 15-April1909" => "NBS CIRC 15-April1909",
    "NBS CIRC 11e2-1915" => "NBS CIRC 11e2.1915",
    # the edition marker canonicalizes to uppercase
    "NBS CIRC 25e" => "NBS CIRC 25E",
    # first/second_number arrive via a composite hash return (SP report number)
    "NIST SP 800-53" => "NIST SP 800-53",
    "NBS BH 3nA" => "NBS BH 3nA",
  }.each do |input, rendered|
    describe input.inspect do
      subject(:id) { Pubid::Nist.parse(input) }

      it "renders the attested face" do
        expect(id.to_s).to eq(rendered)
      end

      it "restores an == identifier from its hash" do
        back = Pubid::Nist::Identifier.from_hash(id.to_hash)

        expect(back).to eq(id)
        expect(back.hash).to eq(id.hash)
        expect(back.to_s).to eq(rendered)
      end

      it "carries the intermediates on the parse and not on the row, equality-ignored" do
        row = Pubid::Nist::Identifier.from_hash(id.to_hash)

        expect(id.first_number).not_to be_nil
        expect(row.first_number).to be_nil
        expect(id == row).to be(true)
        expect(row == id).to be(true)
        expect(id === row).to be(true)
        expect(row === id).to be(true)
      end
    end
  end

  it "keeps the historical month+year edition id nil on both paths" do
    id = Pubid::Nist.parse("NBS CIRC 15-April1909")
    back = Pubid::Nist::Identifier.from_hash(id.to_hash)

    expect(id.edition.id).to be_nil
    expect(back.edition.id).to be_nil
    expect(back.edition).to eq(id.edition)
  end
end
