# frozen_string_literal: true

require "spec_helper"

RSpec.describe Pubid::Cie::Identifiers::Corrigendum do
  let(:consolidated) { "CIE 249:2022-Cor1" }
  let(:numbered) { "CIE 232:2019/Cor1:2020" }

  describe "the consolidated dash face (relaton-data-cie#12)" do
    subject(:identifier) { Pubid::Cie.parse(consolidated) }

    it "wraps the base standard and carries no corrigendum year" do
      expect(identifier).to be_a(described_class)
      expect(identifier.base).to be_a(Pubid::Cie::Identifiers::Standard)
      expect(identifier.base.number).to eq("249")
      expect(identifier.base.year).to eq("2022")
      expect(identifier.number).to eq("1")
      expect(identifier.year).to be_nil
      expect(identifier.supplement_type).to eq(:corrigendum)
      expect(identifier.supplement_year).to be_nil
    end

    it "renders the attested spelling back" do
      expect(identifier.to_s).to eq(consolidated)
    end

    it "round-trips its canonical hash" do
      expect(Pubid::Cie::Identifier.from_hash(identifier.to_hash))
        .to eq(identifier)
      expect(identifier.to_hash).to eq({
        "_type" => "pubid:cie:corrigendum",
        "number" => "1",
        "base" => {
          "_type" => "pubid:cie:standard",
          "number" => "249",
          "year" => "2022",
        },
      })
    end

    it "keys the origin document under its root standard number" do
      expect(identifier.root).to be(identifier.base)
      expect(identifier.root.number).to eq("249")
    end

    it "emits and re-parses the pubid-scheme URN" do
      urn = Pubid::PubidUrn.generate(identifier)

      expect(urn).to eq("urn:pubid:cie:std:249:year-2022:cor:1")
      expect(Pubid::PubidUrn.parse(urn)).to eq(identifier)
    end
  end

  describe "the numbered slash face" do
    subject(:identifier) { Pubid::Cie.parse(numbered) }

    it "keeps its year-bearing rendering, hash, and URN" do
      expect(identifier.year).to eq("2020")
      expect(identifier.to_s).to eq(numbered)
      expect(identifier.to_hash).to eq({
        "_type" => "pubid:cie:corrigendum",
        "number" => "1",
        "base" => {
          "_type" => "pubid:cie:standard",
          "number" => "232",
          "year" => "2019",
        },
        "year" => "2020",
      })
      expect(identifier.to_pubid_urn)
        .to eq("urn:pubid:cie:std:232:year-2019:cor:1:year-2020")
    end

    it "keeps wrapping a supplement base" do
      cor = Pubid::Cie.parse("CIE 198-SP1.4:2011/Cor1:2013")

      expect(cor.base).to be_a(Pubid::Cie::Identifiers::Supplement)
      expect(cor.to_s).to eq("CIE 198-SP1.4:2011/Cor1:2013")
      expect(cor.root.number).to eq("198")
    end
  end

  describe "the uniform parse contract" do
    it "rejects a non-String, an over-long string, and the unattested faces" do
      expect { Pubid::Cie.parse(123) }.to raise_error(ArgumentError)
      expect do
        Pubid::Cie.parse("CIE #{'9' * Pubid::MAX_INPUT_LENGTH}")
      end.to raise_error(ArgumentError)
      ["CIE 249:2022/Cor1", "CIE 249:2022-Cor 1", "CIE 249:2022 Cor1"]
        .each do |input|
          expect { Pubid::Cie.parse(input) }
            .to raise_error(Pubid::Errors::ParseError)
        end
    end
  end
end
