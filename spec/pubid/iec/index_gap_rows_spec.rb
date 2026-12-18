# frozen_string_literal: true

require "spec_helper"

# The rows the widened grammar reads and the machine index was dropping
# (pubid-grammar#187; the IEC side of the relaton-data-iec index-gap round
# 2026-12-13): working-programme rows with a truncated or committee-scoped
# designation, the database marker after the edition, the doubled Guide
# word, the spelled-out edition inside the designation and the webstore's
# doubled copublisher slash (owner ruling 2026-12-18). A serialized
# parse tree printed in the identifier's place stays rejected.
RSpec.describe "IEC index-gap rows" do
  def parse(str)
    Pubid::Iec.parse(str)
  end

  describe "working-programme rows" do
    # A work-programme registration renders bare, as it is written: its
    # number is TC-scoped, not an IEC document number.
    {
      "PWI 4 ED" => ["PWI 4", { number: "4" }, nil],
      "PNW CIS/A-40-1 ED1" => ["PNW CIS/A-40-1 ED1",
                               { number: "CIS/A", part: "40", subpart: "1" },
                               nil],
      "PNW JTC1/SC 25-2775 ED1" => ["PNW JTC1/SC 25-2775 ED1",
                                    { number: "JTC1/SC 25", part: "2775" },
                                    nil],
      "prePNW TS 101-4 ED1" => ["prePNW TS 101-4 ED1",
                                { number: "101", part: "4" }, "TS"],
      "PREDTR TR 103-1" => ["PREDTR TR 103-1",
                            { number: "103", part: "1" }, "TR"],
    }.each do |input, (rendered, fields, wp_type)|
      context input do
        let(:id) { parse(input) }

        it "parses as a working document" do
          expect(id).to be_a(Pubid::Iec::Identifiers::WorkingDocument)
          expect(id.wp_stage).to eq(input.split.first)
        end

        it "keeps the TC-scoped designation" do
          fields.each do |attr, value|
            expect(id.public_send(attr)).to eq(value), attr.to_s
          end
          expect(id.wp_type&.strip).to eq(wp_type) if wp_type
        end

        it "renders #{rendered.inspect}" do
          expect(id.to_s).to eq(rendered)
        end

        it "round-trips through from_hash" do
          back = Pubid::Iec::Identifier.from_hash(id.to_hash)
          expect(back).to eq(id)
          expect(back.to_hash).to eq(id.to_hash)
        end
      end
    end

    it "a stage token alone is still not an identifier" do
      expect { parse("PWI") }.to raise_error(Pubid::Errors::ParseError)
      expect { parse("PREPNW") }.to raise_error(Pubid::Errors::ParseError)
    end
  end

  describe "the database marker after the edition" do
    {
      "IEC 60050 ED0 DB" => { number: "60050", edition: "0" },
      "IEC 60417:2026 ED1 DB" => { number: "60417", edition: "1" },
    }.each do |input, fields|
      context input do
        let(:id) { parse(input) }

        it "parses as a database record" do
          expect(id).to be_a(Pubid::Iec::Identifiers::InternationalStandard)
          expect(id.database).to be(true)
          expect(id.number).to eq(fields[:number])
          expect(id.edition.number).to eq(fields[:edition])
        end

        it "renders the input back byte-identically" do
          expect(id.to_s).to eq(input)
        end

        it "round-trips through from_hash" do
          back = Pubid::Iec::Identifier.from_hash(id.to_hash)
          expect(back).to eq(id)
          expect(back.to_hash).to eq(id.to_hash)
        end
      end
    end
  end

  describe "the doubled Guide word" do
    # "IEC GUIDE Guide 124 ED1": the repeated word carries no information
    # of its own — the type slot already holds it — so the canonical face
    # collapses it.
    let(:id) { parse("IEC GUIDE Guide 124 ED1") }
    let(:single) { parse("IEC GUIDE 124 ED1") }

    it "is the same identifier as the single-word face" do
      expect(id).to eq(single)
    end

    it "parses as a Guide" do
      expect(id).to be_a(Pubid::Iec::Identifiers::Guide)
      expect(id.number).to eq("124")
    end

    it "renders the canonical face" do
      expect(id.to_s).to eq("IEC GUIDE 124 ED1")
    end

    it "round-trips through from_hash" do
      expect(Pubid::Iec::Identifier.from_hash(id.to_hash)).to eq(id)
    end
  end

  describe "the spelled-out edition" do
    # "IEC TR 63098-5-EDITION 1 ED1": the spelled edition is the record's
    # edition and the abbreviated ED1 repeats it, so both collapse onto the
    # one edition facet.
    let(:id) { parse("IEC TR 63098-5-EDITION 1 ED1") }

    it "parses as a technical report" do
      expect(id).to be_a(Pubid::Iec::Identifiers::TechnicalReport)
      expect(id.number).to eq("63098")
      expect(id.part).to eq("5")
    end

    it "holds the edition once" do
      expect(id.edition.number).to eq("1")
    end

    it "renders the abbreviated face" do
      expect(id.to_s).to eq("IEC TR 63098-5 ED1")
    end

    it "re-parses its own rendering to an equal identifier" do
      expect(parse(id.to_s)).to eq(id)
    end

    it "round-trips through from_hash" do
      expect(Pubid::Iec::Identifier.from_hash(id.to_hash)).to eq(id)
    end
  end

  describe "the webstore's doubled copublisher slash" do
    # The project pages print a doubled slash between the joint
    # publishers (relaton-data-iec#18 residual): read as the single-slash
    # joint face.
    {
      "IEC//IEEE// 63195-2 ED2" => "IEC/IEEE 63195-2 ED2",
      "IEC//IEEE// 63195-3 ED1" => "IEC/IEEE 63195-3 ED1",
      "IEC//IEEE// 63195-4 ED1" => "IEC/IEEE 63195-4 ED1",
      "IEC//IEEE// 63480 ED1" => "IEC/IEEE 63480 ED1",
      "IEC//IEEE/// PAS 62209-5 ED1" => "IEC/IEEE PAS 62209-5 ED1",
      "ISO//IEC// 14763-6 ED1" => "ISO/IEC 14763-6 ED1",
      "ISO//IEC// 30153 ED1" => "ISO/IEC 30153 ED1",
      "ISO//IEC// 30208 ED1" => "ISO/IEC 30208 ED1",
      "ISO//IEC// 40173 ED1" => "ISO/IEC 40173 ED1",
    }.each do |input, canonical|
      it "reads #{input}" do
        id = parse(input)
        expect(id.to_s).to eq(canonical)
        expect(parse(id.to_s).to_hash).to eq(id.to_hash)
      end
    end
  end

  describe "the malformed source records stay rejected" do
    # A serialized parse tree printed in the identifier's place.
    [
      'IEC [{digit: "6"}, {digit: "0"}]/FRAG[{digit: "1"}] ED4'
    ].each do |bad|
      it bad do
        expect { parse(bad) }.to raise_error(Pubid::Errors::ParseError)
      end
    end
  end
end
