# frozen_string_literal: true

require "spec_helper"

# relaton-fetch#62 — a bare adopted (resold) designation carrying the
# catalogue's reaffirmation marker (`ISO 5963:1985 (R07)`, `ISO 5815-2:2003
# (R08) Ed 1`) keeps the marker: the BSI builder extracts `(Rnn)` before the
# foreign parse and applies it back to the foreign identifier's own
# `reaffirmation_year` slot. Rendering is idempotent and the `(Rnn) Ed N`
# spelling folds the edition away without losing the reaffirmation.
RSpec.describe "Pubid::Bsi bare adopted designation reaffirmation (relaton-fetch#62)" do
  def parse(string)
    Pubid::Bsi::Identifier.parse(string)
  end

  {
    "ISO 5963:1985 (R07)" => "ISO 5963:1985 (R07)",
    "ISO 15605:2000 Ed 1 (R10)" => "ISO 15605:2000 (R10)",
    "ISO GUIDE 27:1983 (R10)" => "ISO Guide 27:1983 (R10)",
    "ISO/IEC GUIDE 23:1982 (R10)" => "ISO/IEC Guide 23:1982 (R10)",
    "ISO 5815-2:2003 (R08) Ed 1" => "ISO 5815-2:2003 (R08)",
    "ISO/IEC GUIDE28:2004 (R10)Ed 2" => "ISO/IEC Guide 28:2004 (R10)",
  }.each do |input, rendered|
    it "parses #{input.inspect} to #{rendered.inspect}" do
      expect(parse(input).to_s).to eq(rendered)
    end

    it "re-parses the render of #{input.inspect} to the same identity" do
      identifier = parse(input)
      expect(parse(identifier.to_s).to_s).to eq(identifier.to_s)
    end

    it "round-trips #{input.inspect} through to_hash and from_hash" do
      identifier = parse(input)
      expect(Pubid::Bsi::Identifier.from_hash(identifier.to_hash).to_hash).to eq(identifier.to_hash)
    end
  end
end
