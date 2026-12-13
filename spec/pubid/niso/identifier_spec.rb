# frozen_string_literal: true

require "spec_helper"

RSpec.describe Pubid::Niso do
  describe ".parse" do
    it "parses number-first recommended practices" do
      id = described_class.parse("NISO RP-30-2020")
      expect(id).to be_a(Pubid::Niso::Identifiers::Rp)
      expect(id.number).to eq("30")
      expect(id.date.year).to eq("2020")
      expect(id.year_first).to be_nil
      expect(id.to_s).to eq("NISO RP-30-2020")
      expect(id.to_urn).to eq("urn:niso:rp:30:2020")
    end

    it "parses year-first 2005-2006 recommended practices and preserves print order" do
      id = described_class.parse("NISO RP-2005-02")
      expect(id).to be_a(Pubid::Niso::Identifiers::Rp)
      expect(id.number).to eq("02")
      expect(id.date.year).to eq("2005")
      expect(id.year_first).to be(true)
      expect(id.to_s).to eq("NISO RP-2005-02")
      expect(id.to_urn).to eq("urn:niso:rp:2005:02")
    end

    it "parses technical reports" do
      id = described_class.parse("NISO TR-06-2017")
      expect(id).to be_a(Pubid::Niso::Identifiers::Tr)
      expect(id.number).to eq("06")
      expect(id.date.year).to eq("2017")
      expect(id.to_s).to eq("NISO TR-06-2017")
      expect(id.to_urn).to eq("urn:niso:tr:06:2017")
    end

    it "round-trips through to_hash / from_hash and PubidUrn" do
      %w[NISO\ RP-30-2020 NISO\ RP-2005-02 NISO\ TR-06-2017].each do |raw|
        id = described_class.parse(raw)
        expect(Pubid.from_hash(id.to_hash).to_s).to eq(raw)
        expect(Pubid::PubidUrn.parse(id.to_pubid_urn).to_s).to eq(raw)
        expect(Pubid::Niso::UrnParser.parse(id.to_urn).to_s).to eq(raw)
      end
    end

    it "parses undated references (the separable trailing year)" do
      id = described_class.parse("NISO RP-30")
      expect(id).to be_a(Pubid::Niso::Identifiers::Rp)
      expect(id.number).to eq("30")
      expect(id.date).to be_nil
      expect(id.to_s).to eq("NISO RP-30")
      expect(id).to eq(described_class.parse("NISO RP-30-2020").exclude(:date))
    end

    it "rejects ANSI/NISO joint designations and malformed inputs" do
      %w[ANSI/NISO\ Z39.88-2004 NISO\ RP-30-20201 NISO\ SP-30-2020].each do |bad|
        expect { described_class.parse(bad) }.to raise_error(Pubid::Errors::ParseError)
      end
    end
  end
end
