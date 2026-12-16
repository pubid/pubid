# frozen_string_literal: true

require "spec_helper"

RSpec.describe "BSH URN round-trip" do
  describe "#to_urn" do
    it "emits urn:bsh:publication:<number>" do
      expect(Pubid::Bsh.parse("BSH 20061").to_urn)
        .to eq("urn:bsh:publication:20061")
    end
  end

  describe "UrnParser" do
    it "rebuilds the printed identifier from the URN" do
      expect(Pubid::Bsh::UrnParser.parse("urn:bsh:publication:20061").to_s)
        .to eq("BSH 20061")
    end

    it "round-trips URN → identifier → URN" do
      %w[BSH\ 20061 BSH\ 5000 BSH\ 00000].each do |ref|
        urn = Pubid::Bsh.parse(ref).to_urn
        expect(Pubid::Bsh::UrnParser.parse(urn).to_urn).to eq(urn)
      end
    end
  end
end
