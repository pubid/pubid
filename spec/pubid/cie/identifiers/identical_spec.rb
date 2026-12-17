# frozen_string_literal: true

require "spec_helper"
require_relative "../../../../lib/pubid/cie/identifiers/identical"

RSpec.describe Pubid::Cie::Identifiers::Identical do
  describe "parenthesised identical form" do
    let(:input) { "CIE S 014-4/E:2007 (ISO 11664-4:2008)" }
    let(:id) { Pubid::Cie.parse(input) }

    it "parses as Identical and round-trips" do
      expect(id).to be_a(described_class)
      expect(id.to_s).to eq(input)
      expect(id.iso_reference).to eq("11664-4:2008")
      expect(id.joint).to be(false)
    end

    it "round-trips through to_hash/from_hash" do
      hash = id.to_hash
      expect(Pubid::Cie::Identifier.from_hash(hash).to_hash).to eq(hash)
    end
  end

  describe "pipe-separated joint form" do
    let(:input) { "CIE S 014-4/E:2007 | ISO 11664-4:2008(E)" }
    let(:id) { Pubid::Cie.parse(input) }

    it "parses as Identical and renders CIE-first" do
      expect(id).to be_a(described_class)
      expect(id.to_s).to eq(input)
      expect(id.iso_reference).to eq("11664-4:2008(E)")
      expect(id.joint).to be(true)
    end

    it "parses its CIE designation fields" do
      expect(id.number).to eq("014")
      expect(id.part).to eq("4")
      expect(id.s_prefix).to be(true)
      expect(id.year).to eq("2007")
      expect(id.language.code).to eq("E")
      expect(id.language.format).to eq("slash_colon")
    end

    it "routes through Pubid.parse" do
      expect(Pubid.parse(input)).to be_a(described_class)
    end

    it "round-trips through to_hash/from_hash" do
      hash = id.to_hash
      expect(Pubid::Cie::Identifier.from_hash(hash).to_hash).to eq(hash)
      expect(Pubid::Identifier.from_hash(hash).to_s).to eq(input)
    end

    it "round-trips through the pubid-scheme URN" do
      urn = id.to_pubid_urn
      expect(Pubid.parse_urn(urn).to_hash).to eq(id.to_hash)
      expect(Pubid.parse_urn(urn).to_s).to eq(input)
    end

    it "is the same document as the parenthesised form" do
      parenthesised =
        Pubid::Cie.parse("CIE S 014-4/E:2007 (ISO 11664-4:2008(E))")
      expect(id).to eq(parenthesised)
      expect(id === parenthesised).to be(true)
      expect(parenthesised === id).to be(true)
    end
  end
end
