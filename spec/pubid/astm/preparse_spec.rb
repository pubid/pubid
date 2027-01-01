# frozen_string_literal: true

require "spec_helper"

# The DOI-slug spellings of relaton-data-astm (relaton-data-astm#1): the ASTM
# Crossref deposit encodes the designation in its DOI suffix, and the crawler
# read that suffix back verbatim. `Pubid::Astm::Identifier.preparse` folds
# each onto the printed designation the grammar reads; the parse is
# normalising, so `to_s` renders the printed face and the hash equals the
# printed form's.
RSpec.describe Pubid::Astm::Identifier, ".preparse" do
  RESIDUAL_SLUGS = {
    # dual unit glued on the DOI suffix, and the dual unit's M dropped
    "ASTM A441A441M-85" => "ASTM A441/A441M-85",
    "ASTM A680A680M-81E1" => "ASTM A680/A680M-81E1",
    "ASTM A840A840M-91R96E1" => "ASTM A840/A840M-91R96E1",
    "ASTM A0199/A0199" => "ASTM A0199/A0199M",
    # the jointly published families, publisher marks glued on the suffix
    "ASTM ISOASTM51026-15" => "ASTM ISO/ASTM 51026-15",
    "ASTM ISOASTM51310-04R12" => "ASTM ISO/ASTM 51310-04R12",
    "ASTM ANSIASTMISO55000-24" => "ASTM ANSI/ASTM/ISO 55000-24",
    "ASTM ANSIASTMISO55000" => "ASTM ANSI/ASTM/ISO 55000",
    "ASTM NACEASTMG0031-12" => "ASTM NACE/ASTM G0031-12",
    "ASTM NACEASTMG0031-72R04" => "ASTM NACE/ASTM G0031-72R04",
    "ASTM IEC/ASTM62885.6-18" => "ASTM IEC/ASTM 62885-6-18",
    "ASTM IEC/ASTM62885.7-20" => "ASTM IEC/ASTM 62885-7-20",
    "ASTM 10.1520/IEC/ASTM62885.6-18" => "ASTM IEC/ASTM 62885-6-18",
    # reapproval-year spellings
    "ASTM A0695-90B95E01" => "ASTM A0695-90B(1995)E01",
    "ASTM B0567-98R09A" => "ASTM B0567-98(2009A)",
  }.freeze

  RESIDUAL_SLUGS.each do |printed, grammar_form|
    it "folds #{printed.inspect} to #{grammar_form.inspect}" do
      expect(described_class.preparse(printed)).to eq(grammar_form)

      id = described_class.parse(printed)
      canonical = described_class.parse(grammar_form)

      expect(id.to_s).to eq(canonical.to_s)
      expect(id.to_hash).to eq(canonical.to_hash)
      expect(described_class.parse(id.to_s).to_hash).to eq(id.to_hash)
      expect(described_class.from_hash(id.to_hash).to_hash).to eq(id.to_hash)
    end
  end

  it "leaves the printed forms and the canonical spellings untouched" do
    [
      "ASTM A441/A441M-85",
      "ASTM ISO/ASTM 51026-15",
      "ASTM NACE/ASTM G0031-12",
      "ASTM A0695-90B(1995)E01",
      "ASTM A0001-00R05",
      "ASTM R0028",
    ].each { |id| expect(described_class.preparse(id)).to eq(id) }
  end

  it "keeps the BSI catalogue folds" do
    expect(described_class.preparse("ASTM AIIMASTM - BP-01-08"))
      .to eq("ASTM BP01-08")
    expect(described_class.preparse("ASTM D7365 - 09A(2015"))
      .to eq("ASTM D7365 - 09A(2015)")
  end

  # The ASTM R-series publications (the store's PDF-only manuals): a bare R
  # and a four-digit number, read by the grammar as the designation ("R"
  # letter family alone, no fold).
  it "reads the R-series designations" do
    %w[ASTM\ R0028 ASTM\ R0030 ASTM\ R0069 ASTM\ R0070 ASTM\ R0143].each do |ref|
      id = described_class.parse(ref)

      expect(id.to_s).to eq(ref)
      expect(id.code.letter).to eq("R")
      expect(id.root.number.to_s).to eq(ref.split("R").last)
    end
  end

  it "does not fold the records that are not designations" do
    [
      "ASTM E0255-07R14-E010114",
      "ASTM E1361-02R14E01-E010114",
      "ASTM MNLDS67D2016FM",
    ].each do |ref|
      expect(described_class.preparse(ref)).to eq(ref)
      expect { described_class.parse(ref) }.to raise_error(Pubid::Errors::ParseError)
    end
  end

  it "reads the jointly published families in the ASTM catalogue face" do
    {
      "ASTM ISOASTM51026-15" => "ISO/ASTM 51026-15",
      "ASTM ANSIASTMISO55000-24" => "ANSI/ASTM/ISO 55000-24",
      "ASTM NACEASTMG0031-12" => "NACE/ASTM G0031-12",
      "ASTM IEC/ASTM62885.6-18" => "IEC/ASTM 62885-6-18",
    }.each do |printed, rendered|
      id = described_class.parse(printed)

      expect(id.to_s).to eq(rendered)
      expect(id.to_hash).to eq(described_class.parse(rendered).to_hash)
    end
  end
end
