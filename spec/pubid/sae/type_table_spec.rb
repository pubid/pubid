# frozen_string_literal: true

require "spec_helper"
require "json"

# The grammar's doc_type alternatives (data/parg/sae.json) and the Ruby type
# table (Pubid::Sae::Components::Type::TYPES) describe one list. The grammar
# must read every family the builder can store, in both spellings, longest
# first, and nothing the builder cannot canonicalize.
RSpec.describe Pubid::Sae::Components::Type do
  let(:source) do
    path = File.expand_path("../../../data/parg/sae.json", __dir__)
    JSON.parse(File.read(path)).fetch("source")
  end

  let(:alternatives) do
    rule = source[/^\s*doc_type = \((.*)\) as type$/, 1]
    rule.scan(/"([^"]+)"/).flatten
  end

  # The legacy_type rule reads the lettered families whose number shape
  # differs (a decimal); they live outside doc_type and outside TYPES, in
  # Type::LEGACY_TYPES.
  let(:legacy_alternatives) do
    rule = source[/^\s*legacy_type = \((.*)\) as type$/, 1]
    rule.scan(/"([^"]+)"/).flatten
  end

  let(:expected) do
    keys = described_class::TYPES.keys
    (keys + keys.map { |k| k.delete("-") }).uniq
  end

  it "lists every family in both spellings, and nothing else" do
    expect(alternatives).to match_array(expected)
  end

  it "lists every legacy family, and nothing else" do
    expect(legacy_alternatives)
      .to match_array(described_class::LEGACY_TYPES.keys)
  end

  it "orders the alternatives so no earlier one is a prefix of a later one" do
    alternatives.each_with_index do |alt, i|
      later = alternatives[(i + 1)..].select { |b| b.start_with?(alt) }
      expect(later).to be_empty, "#{alt} shadows #{later.join(', ')}"
    end
  end

  it "canonicalizes each spelling to its printed form" do
    expect(described_class.canonical("AMSQQA")).to eq("AMS-QQ-A")
    expect(described_class.canonical("ams-qq-a")).to eq("AMS-QQ-A")
    expect(described_class.canonical("J")).to eq("J")
    expect(described_class.canonical("XYZ")).to be_nil
  end

  it "prints the legacy families' own separator" do
    # "SAE B-92.1" and "SAE AE4L-78" keep their series hyphen; AMSHHG,
    # AMSLP, ANSIB and ARIC print the number glued.
    expect(described_class.new(abbr: "B").separator).to eq("-")
    expect(described_class.new(abbr: "AE4L").separator).to eq("-")
    expect(described_class.new(abbr: "AMSHHG").separator).to eq("")
    expect(described_class.new(abbr: "ANSIB").separator).to eq("")
  end
end
