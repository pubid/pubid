# frozen_string_literal: true

require "spec_helper"

# The residual designations of pubid#941 — the forms the wave forgot after
# the BSI storefront measurement landed, replayed from the issue body and
# the MOBILUS harvest (620 designators, 556 SAE-native):
#
#   SAE1007A, SAE1008A, SAE1010A, SAE1025, SAE1026, SAE6906A, SAE8579
#       the glued numeric series (MOBILUS product codes) and the
#       storefront's spaced `SAE 1007A:2024`
#   SAE AS12810AR-6, SAE AS12840AR-5
#       the AS Amendment Record tail: AR prints before the dash number
#   SAEJ3097/ANSIZ26.1_202604
#       the glued joint spelling of the J3097 / ANSI Z26.1 standard
#   SAE J1349_202511:2025 ...
#       the BSI storefront's publication-year twin after the stabilised date
#
# The baked 0.3.0 grammar reads none of the glued shapes, so the parse
# normalizes them before the grammar (Pubid::Sae::Identifier.preparse) and
# the builder puts the AR tail back in printed order. Every row must be a
# Pubid::Sae::Identifier that round-trips through to_s, to_hash/from_hash
# and the URN.
module SaeResidual941Spec
  # input => [rendered, { attribute => value }]
  CASES = {
    # the glued numeric series: the SAE family's number with no family
    # token; the canonical spelling carries the family token (the wave-4
    # "SAE SAE1001" row, relaton-data-sae's primary docidentifier).
    "SAE1007A" => ["SAE SAE1007A",
                   { type: "SAE", number: "1007", revision: "A" }],
    "SAE1008A" => ["SAE SAE1008A",
                   { type: "SAE", number: "1008", revision: "A" }],
    "SAE1010A" => ["SAE SAE1010A",
                   { type: "SAE", number: "1010", revision: "A" }],
    "SAE1025" => ["SAE SAE1025",
                  { type: "SAE", number: "1025", revision: nil }],
    "SAE1026" => ["SAE SAE1026",
                  { type: "SAE", number: "1026", revision: nil }],
    "SAE6906A" => ["SAE SAE6906A",
                   { type: "SAE", number: "6906", revision: "A" }],
    "SAE8579" => ["SAE SAE8579",
                  { type: "SAE", number: "8579", revision: nil }],
    # the storefront's primary designator prints the same family spaced
    "SAE 1007A:2024" => ["SAE SAE1007A:2024",
                         { type: "SAE", number: "1007", revision: "A",
                           year: 2024 }],
    # the AS Amendment Record tail: AR prints before the dash number
    "SAE AS12810AR-6" => ["SAE AS12810AR-6",
                          { type: "AS", number: "12810AR-6", revision: nil }],
    "SAE AS12840AR-5" => ["SAE AS12840AR-5",
                          { type: "AS", number: "12840AR-5", revision: nil }],
    # the glued joint spelling normalizes to SAE's own canonical code
    "SAEJ3097/ANSIZ26.1_202604" => ["SAE J3097Z26_202604",
                                    { type: "J", number: "3097Z26",
                                      year: 2026, month: 4 }],
    # the BSI storefront's publication-year twin after the stabilised date;
    # the agreed year is identity, the repeated twin is not kept on render
    "SAE J1349_202511:2025" => ["SAE J1349_202511",
                                { type: "J", number: "1349",
                                  year: 2025, month: 11 }],
    "SAE J1995_202509:2025" => ["SAE J1995_202509",
                                { type: "J", number: "1995",
                                  year: 2025, month: 9 }],
    "SAE J285_202507:2025" => ["SAE J285_202507",
                               { type: "J", number: "285",
                                 year: 2025, month: 7 }],
    "SAE J2134_202507:2025" => ["SAE J2134_202507",
                                { type: "J", number: "2134",
                                  year: 2025, month: 7 }],
    "SAE J513_202507:2025" => ["SAE J513_202507",
                               { type: "J", number: "513",
                                 year: 2025, month: 7 }],
    # the storefront's classed AMS print: canonicalized to AMS-C, year kept
    "SAE AMS C27725E:2025" => ["SAE AMS-C-27725E:2025",
                               { type: "AMS-C", number: "27725",
                                 revision: "E", year: 2025 }],
  }.freeze

  # The glued publisher mark of the storefront's alternate designators
  # (`SAEJ...`, `SAEAS ...`, `SAEAMS ...`) names the spaced document.
  GLUED_ALTS = {
    "SAEJ1349_202511:2025" => "SAE J1349_202511:2025",
    "SAEAS 1007M:2022" => "SAE AS 1007M:2022",
    "SAEAMS C27725E:2025" => "SAE AMS C27725E:2025",
    "SAEAMSC27725E:2025" => "SAE AMSC27725E:2025",
  }.freeze

  # The last comment's residual list, which the wave already reads.
  RESIDUAL_ROWS = %w[
    SAE\ AMS3729A SAE\ AMS4365 SAE\ AS9014A SAE\ AS39029/75A SAE\ J602_201102
  ].freeze

  # The date fields live on the date component.
  def self.read(id, attr)
    case attr
    when :year, :month then id.date&.public_send(attr)
    when :type then id.type.to_s
    else id.public_send(attr)
    end
  end
end

RSpec.describe "SAE residual designation forms (pubid#941)" do
  def parse(str)
    Pubid::Sae.parse(str)
  end

  SaeResidual941Spec::CASES.each do |input, (rendered, attrs)|
    context input do
      let(:id) { parse(input) }

      it "parses as a Pubid::Sae::Identifier" do
        expect(id).to be_a(Pubid::Sae::Identifier)
      end

      it "renders #{rendered}" do
        expect(id.to_s).to eq(rendered)
      end

      it "re-parses its own rendering to the same hash" do
        expect(parse(id.to_s).to_hash).to eq(id.to_hash)
      end

      it "re-parses its own rendering to an equal identifier" do
        expect(parse(id.to_s)).to eq(id)
      end

      attrs.each do |attr, value|
        it "has #{attr} #{value.inspect}" do
          expect(SaeResidual941Spec.read(id, attr)).to eq(value)
        end
      end

      it "round-trips through to_hash/from_hash" do
        back = Pubid::Sae::Identifier.from_hash(id.to_hash)
        expect(back.to_hash).to eq(id.to_hash)
        expect(back).to eq(id)
      end

      it "round-trips through the URN" do
        expect(Pubid::Sae::UrnParser.parse(id.to_urn)).to eq(id)
      end

      it "renders a pubid URN that round-trips" do
        expect(Pubid.parse_pubid_urn(id.to_pubid_urn).to_hash)
          .to eq(id.to_hash)
      end
    end
  end

  SaeResidual941Spec::GLUED_ALTS.each do |glued, spaced|
    it "reads the glued publisher mark #{glued.inspect} as #{spaced.inspect}" do
      expect(parse(glued)).to eq(parse(spaced))
      expect(parse(glued).to_s).to eq(parse(spaced).to_s)
    end
  end

  SaeResidual941Spec::RESIDUAL_ROWS.each do |input|
    it "reads the residual list row #{input.inspect}" do
      id = parse(input)
      expect(parse(id.to_s).to_hash).to eq(id.to_hash)
    end
  end

  describe "the AS Amendment Record tail" do
    it "keeps the record a separate document from its parent" do
      record = parse("SAE AS12810AR-6")
      expect(record.number).to eq("12810AR-6")
      expect(record).not_to eq(parse("SAE AS12810AR"))
      expect(record).not_to eq(parse("SAE AS12810"))
    end

    it "reads the spaced type form too" do
      expect(parse("SAE AS 12810AR-6")).to eq(parse("SAE AS12810AR-6"))
    end

    it "leaves the plain longer tail (no dash) alone" do
      id = parse("SAE AS12810AR")
      expect(id.number).to eq("12810AR")
      expect(id.to_s).to eq("SAE AS12810AR")
    end
  end

  describe "the glued numeric series" do
    it "is the same document as the DOI-derived SAE SAE1007A" do
      expect(parse("SAE1007A")).to eq(parse("SAE SAE1007A"))
      expect(parse("SAE1007A").to_hash).to eq(parse("SAE SAE1007A").to_hash)
    end

    it "keeps the date when the storefront prints it" do
      id = parse("SAE1007A:2024")
      expect(id.to_s).to eq("SAE SAE1007A:2024")
      expect(id.year).to eq(2024)
    end
  end

  describe "the glued joint spelling" do
    it "is the same document as SAE J3097Z26_202604" do
      expect(parse("SAEJ3097/ANSIZ26.1_202604"))
        .to eq(parse("SAE J3097Z26_202604"))
    end
  end
end
