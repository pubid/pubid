# frozen_string_literal: true

require "spec_helper"

# The supplemental, appendix and programme-code designations the machine
# index was dropping (relaton-data-sae#5; the grammar side is
# pubid-grammar#187): a supplement keyed on its parent (AS1339SUP1A), an
# appendix of the parent (AS9000-APPNDX1A), an AMS material part
# (AMS03_28PT1A), a certified-power programme code (CPGM1_07LH6_LC9), a
# section of a slash part (ARP4102/5SECT1), a non-date underscore mark
# (AS6500A_CKLST, ARP4754A_PL_009) and the lettered legacy families
# (AE4L-78, ANSIB92.2M, B-92.1/96).
#
# The wire keys have no dedicated model slot; the builder folds them into
# the designation the printed code carries, so every variant document keeps
# its own index bucket and the render is a fixed point.
module SaeSupplementalDesignationsSpec
  # input => [rendered, { attribute => value }]
  CASES = {
    "SAE AS1946SUP1" => ["SAE AS1946SUP1",
                         { type: "AS", number: "1946SUP1", revision: nil }],
    "SAE AS1946SUP1A" => ["SAE AS1946SUP1A",
                          { type: "AS", number: "1946SUP1", revision: "A" }],
    "SAE AS9000-APPNDX1" => ["SAE AS9000-APPNDX1",
                             { type: "AS", number: "9000-APPNDX1" }],
    "SAE AS9000-APPNDX1A" => ["SAE AS9000-APPNDX1A",
                              { number: "9000-APPNDX1", revision: "A" }],
    "SAE AMS03_28PT1" => ["SAE AMS03_28PT1",
                          { type: "AMS", number: "03_28PT1" }],
    "SAE AMS03_28PT1A" => ["SAE AMS03_28PT1A",
                           { number: "03_28PT1", revision: "A" }],
    "SAE CPCG1_13MYVIPER" => ["SAE CPCG1_13MYVIPER",
                              { type: "CPCG", number: "1_13MYVIPER" }],
    "SAE CPGM1_07LH6_LC9" => ["SAE CPGM1_07LH6_LC9",
                              { type: "CPGM", number: "1_07LH6_LC9" }],
    "SAE ARP4102/5SECT1" => ["SAE ARP4102/5SECT1",
                             { type: "ARP", number: "4102", part: "5SECT1" }],
    "SAE ARP4102/7_APXA" => ["SAE ARP4102/7_APXA",
                             { type: "ARP", number: "4102/7_APXA" }],
    "SAE AS5684_ASCII" => ["SAE AS5684_ASCII",
                           { type: "AS", number: "5684_ASCII" }],
    "SAE AS6500A_CKLST" => ["SAE AS6500A_CKLST",
                            { type: "AS", number: "6500A_CKLST" }],
    "SAE AS9101F_PTBR" => ["SAE AS9101F_PTBR",
                           { type: "AS", number: "9101F_PTBR" }],
    "SAE ARP4754A_PL_009" => ["SAE ARP4754A_PL_009",
                              { type: "ARP", number: "4754A_PL_009" }],
    "SAE AE4L-78" => ["SAE AE4L-78", { type: "AE4L", number: "78" }],
    "SAE AMSHHG101A" => ["SAE AMSHHG101A",
                         { type: "AMSHHG", number: "101", revision: "A" }],
    "SAE AMSLP390" => ["SAE AMSLP390", { type: "AMSLP", number: "390" }],
    "SAE ANSIB92.2M" => ["SAE ANSIB92.2M",
                         { type: "ANSIB", number: "92.2", revision: "M" }],
    "SAE ARIC758-2" => ["SAE ARIC758-2",
                        { type: "ARIC", number: "758-2", revision: nil }],
    "SAE B-92.1/96" => ["SAE B-92.1/96",
                        { type: "B", number: "92.1", part: "96" }],
    "SAE B-92.1B" => ["SAE B-92.1B",
                      { type: "B", number: "92.1", revision: "B" }],
  }.freeze

  def self.read(id, attr)
    case attr
    when :year, :month then id.date&.public_send(attr)
    when :type then id.type.to_s
    else id.public_send(attr)
    end
  end
end

RSpec.describe "SAE supplemental, appendix and programme-code designations" do
  def parse(str)
    Pubid::Sae.parse(str)
  end

  SaeSupplementalDesignationsSpec::CASES.each do |input, (rendered, attrs)|
    context input do
      let(:id) { parse(input) }

      it "renders #{rendered}" do
        expect(id.to_s).to eq(rendered)
      end

      it "re-parses its own rendering to an equal identifier" do
        expect(parse(id.to_s)).to eq(id)
      end

      attrs.each do |attr, value|
        it "has #{attr} #{value.inspect}" do
          expect(SaeSupplementalDesignationsSpec.read(id, attr)).to eq(value)
        end
      end

      it "round-trips through to_hash/from_hash" do
        back = Pubid::Sae::Identifier.from_hash(id.to_hash)
        expect(back).to eq(id)
        expect(back.to_hash).to eq(id.to_hash)
      end

      it "round-trips through the URN" do
        expect(Pubid::Sae::UrnParser.parse(id.to_urn)).to eq(id)
      end
    end
  end

  it "gives every distinct code its own to_hash, URN and MR string" do
    codes = SaeSupplementalDesignationsSpec::CASES.values.map(&:first).uniq
    ids = codes.map { |s| parse(s) }
    expect(ids.map(&:to_hash).uniq.size).to eq(ids.size)
    expect(ids.map(&:to_urn).uniq.size).to eq(ids.size)
    expect(ids.map(&:to_mr_string).uniq.size).to eq(ids.size)
  end

  describe "the variant documents keep their own buckets" do
    # A supplement, an appendix and a material part are documents keyed on
    # their parent: the parent's bucket does not match them, and the folded
    # document matches every revision of itself.
    it "does not match a supplement from a supplement-less reference" do
      expect(parse("SAE AS1946") === parse("SAE AS1946SUP1")).to be(false)
      expect(parse("SAE AS1946SUP1") === parse("SAE AS1946SUP1A")).to be(true)
    end

    it "does not match an appendix from an appendix-less reference" do
      expect(parse("SAE AS9000") === parse("SAE AS9000-APPNDX1")).to be(false)
    end

    it "does not match a material part from a part-less reference" do
      expect(parse("SAE AMS03") === parse("SAE AMS03_28PT1")).to be(false)
      expect(parse("SAE AMS03_28PT1") === parse("SAE AMS03_28PT1A"))
        .to be(true)
    end

    it "does not match a section from a bare part" do
      expect(parse("SAE ARP4102/5") === parse("SAE ARP4102/5SECT1"))
        .to be(false)
    end

    it "does not match a marked variant from its parent" do
      expect(parse("SAE AS6969") === parse("SAE AS6969_DA")).to be(false)
      expect(parse("SAE AS6500A") === parse("SAE AS6500A_CKLST")).to be(false)
    end

    it "gives every certified product its own bucket" do
      expect(parse("SAE CPGM1_07LH6_LC9") === parse("SAE CPGM1_HHR"))
        .to be(false)
    end
  end

  describe "revises apart from the folded document" do
    it "keeps the supplement's revision out of the parent's" do
      expect(parse("SAE AS1946SUP1A").root.number).to eq("1946SUP1")
      expect(parse("SAE ARP4737SUP1") === parse("SAE ARP4737SUP1A"))
        .to be(true)
    end
  end

  describe "rejects" do
    # A revision letter before a part has no place in the model (the same
    # ruling as the tail revision), for a supplement as for a tail.
    ["SAE AS1339SUP1A/2", "SAE AS9000-APPNDX1A/2", "SAE AMS03_28PT1A/2",
     "SAE CPGM2016", "SAE CPGM2016_16SPKMR8"].each do |bad|
      it bad do
        expect { parse(bad) }.to raise_error(Pubid::Errors::ParseError)
      end
    end
  end
end
