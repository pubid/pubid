require_relative "../../spec_helper"

# The Ruby-side pre-parse in Pubid::Bsi::Identifier.parse (pubid#912
# Tranche A): the `BSI` prefix strip, then the spelling variants the
# baked grammar does not model. The printed spelling differs, the
# document is the same, so `to_s` renders the canonical spelling and
# the URN equals the canonical form's.
RSpec.describe Pubid::Bsi::Identifier, ".preparse" do
  {
    "Bs 434:1931" => "BS 434:1931",
    "BS ENISO 14951-10:1999" => "BS EN ISO 14951-10:1999",
    "NA TO BS EN 1990-2:2026" => "NA to BS EN 1990-2:2026",
    "BS EN 13445‐3:2021+A1:2026" => "BS EN 13445-3:2021+A1:2026",
    "BS 236 1929" => "BS 236:1929",
  }.each do |printed, canonical|
    it "normalizes #{printed.inspect} to the canonical spelling" do
      id = described_class.parse(printed)

      expect(id.to_s).to eq(canonical)
      expect(described_class.parse(id.to_s).to_s).to eq(canonical)
      expect(id.to_urn).to eq(described_class.parse(canonical).to_urn)
    end
  end

  it "leaves a canonical spelling untouched" do
    expect(described_class.preparse("BS 434:1931")).to eq("BS 434:1931")
    expect(described_class.preparse("NA to BS EN 1990-2:2026"))
      .to eq("NA to BS EN 1990-2:2026")
  end

  it "still drops the BSI publisher prefix first" do
    expect(described_class.preparse("BSI PAS 2031:2019")).to eq("PAS 2031:2019")
  end

  it "rewrites only the leading tokens and the trailing year" do
    expect(described_class.preparse("BS 1198, 1199 and 1200:1955"))
      .to eq("BS 1198, 1199 and 1200:1955")
    expect(described_class.preparse("BS 1000 Auxiliaries I(e)-1:1980"))
      .to eq("BS 1000 Auxiliaries I(e)-1:1980")
  end
end
