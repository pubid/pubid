# frozen_string_literal: true

require "spec_helper"

# The two spellings ITU's own /pub/R-REC pages print, which the harvester
# mirrors verbatim (relaton-data-itu#7): a Report's revision carries a space
# before its dash, and a corrigendum is spelled out in full.
RSpec.describe "ITU page spellings" do
  describe "a Report revision behind a space" do
    let(:spaced) { Pubid::Itu.parse("Report ITU-R F.2060 -0") }
    let(:canonical) { Pubid::Itu.parse("Report ITU-R F.2060-0") }

    it "is the same identifier as the unspaced form" do
      expect(spaced).to eq(canonical)
    end

    it "keeps the revision on the report" do
      expect(spaced).to be_a(Pubid::Itu::Identifiers::Report)
      expect(spaced.code.parts).to eq(["0"])
    end

    it "renders the unspaced form" do
      expect(spaced.to_s).to eq("Report ITU-R F.2060-0")
    end
  end

  describe "the corrigendum word" do
    let(:spelled) { Pubid::Itu.parse("ITU-R SM.1448 Corrigendum 1") }
    let(:canonical) { Pubid::Itu.parse("ITU-R SM.1448 Cor 1") }

    it "is the same identifier as the abbreviated form" do
      expect(spelled).to eq(canonical)
    end

    it "parses as a Corrigendum over the base" do
      expect(spelled).to be_a(Pubid::Itu::Identifiers::Corrigendum)
      expect(spelled.number).to eq("1")
      expect(spelled.base.code.number).to eq("1448")
    end

    it "renders the abbreviated face" do
      expect(spelled.to_s).to eq("ITU-R SM.1448 Cor. 1")
    end

    it "round-trips through from_hash" do
      expect(Pubid::Itu::Identifier.from_hash(spelled.to_hash).to_s).to eq("ITU-R SM.1448 Cor. 1")
    end
  end
end
