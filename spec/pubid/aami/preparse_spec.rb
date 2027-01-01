# frozen_string_literal: true

require "spec_helper"

# The AAMI deposit's residual title spellings (relaton-data-aami#1): the
# performance-specification mark printed with a space before it, and a
# corrigendum printed in words before its base designation.
# `Pubid::Aami::Identifier.preparse` folds each onto the grammar's form — a
# normalising parse whose hash equals the canonical form's.
RSpec.describe Pubid::Aami::Identifier, ".preparse" do
  TITLE_SPELLINGS = {
    "AAMI HIT1000-3 (PS):2019" => "AAMI HIT1000-3(PS):2019",
    "AAMI HIT1000-4 (PS):2020" => "AAMI HIT1000-4(PS):2020",
    "Corrigendum 1 to ANSI/AAMI EQ110:2024" =>
      "ANSI/AAMI EQ110:2024 Corrigendum 1",
  }.freeze

  TITLE_SPELLINGS.each do |printed, canonical|
    it "folds #{printed.inspect} to #{canonical.inspect}" do
      expect(described_class.preparse(printed)).to eq(canonical)

      id = described_class.parse(printed)

      expect(id.to_s).to eq(canonical)
      expect(id.to_hash).to eq(described_class.parse(canonical).to_hash)
      expect(described_class.parse(id.to_s).to_hash).to eq(id.to_hash)
      expect(described_class.from_hash(id.to_hash).to_hash).to eq(id.to_hash)
      expect { id.to_pubid_urn }.not_to raise_error
    end
  end

  it "leaves the canonical spellings untouched" do
    [
      "AAMI HIT1000-4(PS):2020",
      "ANSI/AAMI EQ110:2024 Corrigendum 1",
      "AAMI TIR30:2011 (2016)",
    ].each { |id| expect(described_class.preparse(id)).to eq(id) }
  end

  it "carries the corrigendum as the identity facet the grammar models" do
    id = described_class.parse("Corrigendum 1 to ANSI/AAMI EQ110:2024")

    expect(id.series).to eq("EQ")
    expect(id.number).to eq("110")
    expect(id.year).to eq("2024")
    expect(id.corrigendum).to eq("Corrigendum 1")
  end

  # The deposit's title joins amendments with "and" ("ANSI/AAMI/IEC
  # 62304:2006 and A1:2016"); the grammar reads the separator and the
  # amendment's equality ignores it, so it is the same edition as the store's
  # "&" and "/" chains.
  it "reads the deposit's 'and' amendment chain" do
    id = described_class.parse("ANSI/AAMI/IEC 62304:2006 and A1:2016")

    expect(id.to_s).to eq("ANSI/AAMI/IEC 62304:2006 and A1:2016")
    expect(id.year).to eq("2006")
    expect(id.amendments.first.separator).to eq(" and ")
    expect(id.amendments.first.kind).to eq("A")
    expect(id.amendments.first.number).to eq("1")
    expect(id.amendments.first.year).to eq("2016")
    expect(id).to eq(described_class.parse("ANSI/AAMI/IEC 62304:2006 & A1:2016"))
    expect(id).to eq(described_class.parse("ANSI/AAMI/IEC 62304:2006/A1:2016"))
  end
end
