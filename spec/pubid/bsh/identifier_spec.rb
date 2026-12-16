# frozen_string_literal: true

require "spec_helper"

RSpec.describe Pubid::Bsh::Identifier do
  describe ".parse" do
    subject(:parsed) { described_class.parse("BSH 20061") }

    it "parses as a Publication" do
      expect(parsed).to be_a(Pubid::Bsh::Identifiers::Publication)
    end

    it "stores the BSH-Nr. as the number" do
      expect(parsed.number).to eq("20061")
    end

    it "round-trips to its printed form" do
      expect(parsed.to_s).to eq("BSH 20061")
    end

    it "keeps the BSH token as the publisher prefix" do
      expect(parsed.to_s(with_publisher: false)).to eq("20061")
    end

    it "preserves leading zeros in the number" do
      expect(described_class.parse("BSH 00000").number).to eq("00000")
    end

    it "parses every BSH-Nr. in the series inventory" do
      %w[20001 20005 2010 2011 2155 4001 4003 5000 20061].each do |nr|
        expect(described_class.parse("BSH #{nr}").number).to eq(nr)
      end
    end

    it "rejects a non-BSH string" do
      expect { described_class.parse("FOO 20061") }
        .to raise_error(Pubid::Errors::ParseError)
    end

    it "rejects a non-numeric BSH number" do
      expect { described_class.parse("BSH 2006a") }
        .to raise_error(Pubid::Errors::ParseError)
    end
  end

  describe "via the flavor module" do
    it "Pubid::Bsh.parse delegates to the identifier" do
      expect(Pubid::Bsh.parse("BSH 5000").to_s).to eq("BSH 5000")
    end
  end
end
