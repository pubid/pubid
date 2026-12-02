# frozen_string_literal: true

RSpec.describe "NIST NWIRP GCR sub-series and letter-prefixed RPT number " \
               "(relaton-data-nist#37)" do
  def parse(str)
    Pubid::Nist::Identifier.parse(str)
  end

  def round_trip(identifier)
    Pubid::Nist::Identifier.from_hash(identifier.to_hash)
  end

  shared_examples "one identity" do |inputs, short:, mr:, klass:|
    inputs.each do |input|
      context "with #{input}" do
        subject(:identifier) { parse(input) }

        it { is_expected.to be_a(klass) }

        it "renders the short face #{short}" do
          expect(identifier.to_s(:short)).to eq(short)
        end

        it "renders the MR face #{mr}" do
          expect(identifier.to_s(:mr)).to eq(mr)
        end

        it "parses its own faces back to the same identity" do
          expect(parse(identifier.to_s(:short))).to eq(identifier)
          expect(parse(identifier.to_s(:mr))).to eq(identifier)
        end

        it "is equal to the canonical spelling" do
          expect(identifier).to eq(parse(inputs.first))
        end

        it "survives from_hash" do
          expect(round_trip(identifier)).to eq(identifier)
        end

        it "survives the pubid-scheme URN" do
          expect(Pubid.parse_urn(identifier.to_pubid_urn)).to eq(identifier)
        end

        it "is routed to NIST by Pubid.parse" do
          expect(Pubid.parse(input)).to eq(identifier)
        end
      end
    end
  end

  describe "the NWIRP Grant/Contractor Report sub-series" do
    it_behaves_like "one identity",
                    ["NIST NWIRP GCR 1-2", "NIST NWIRP GCR.1-2",
                     "NIST.NWIRP.GCR.1-2"],
                    short: "NIST NWIRP GCR 1-2",
                    mr: "NIST.NWIRP.GCR.1-2",
                    klass: Pubid::Nist::Identifier

    it_behaves_like "one identity",
                    ["NIST NWIRP GCR 1-3", "NIST.NWIRP.GCR.1-3"],
                    short: "NIST NWIRP GCR 1-3",
                    mr: "NIST.NWIRP.GCR.1-3",
                    klass: Pubid::Nist::Identifier

    it "models the publisher and the series apart" do
      identifier = parse("NIST.NWIRP.GCR.1-2")

      expect(identifier.publisher).to eq("NIST")
      expect(identifier.series.to_s).to eq("NWIRP GCR")
    end

    it "is not the NWIRP document of the same number" do
      gcr = parse("NIST NWIRP GCR 1-2")
      nwirp = parse("NIST NWIRP 1-2")

      expect(gcr).not_to eq(nwirp)
      expect(gcr.matches?(nwirp)).to be(false)
      expect(nwirp.matches?(gcr)).to be(false)
    end
  end

  describe "the letter-prefixed NBS report number" do
    it_behaves_like "one identity",
                    ["NBS RPT SA150", "NBS.RPT.SA150"],
                    short: "NBS RPT SA150",
                    mr: "NBS.RPT.SA150",
                    klass: Pubid::Nist::Identifiers::Report

    it "keeps the letters in the number" do
      expect(parse("NBS RPT SA150").number.to_s).to eq("SA150")
    end

    ["NIST SP SA150", "NBS TN SA150", "NBS CIRC SA150"].each do |input|
      it "keeps the letter prefix off #{input}" do
        expect { parse(input) }.to raise_error(Pubid::Errors::ParseError)
      end
    end
  end
end
