# frozen_string_literal: true

require "spec_helper"

# The abbreviated bare `NA<n>` token (pubid#951). The BSI grammar's
# `publisher_or_type` alternative admits `NA` as a bare type token, so
# "NA0008", "NA 0008" and "NA0001-NA0006" parsed into a NationalAnnex with
# no base document. That rendered "NA to BS 0008", which re-parsed as a
# DIFFERENT identifier (an annex with base BS 0008): parse(render(x)) fell
# off the round trip.
#
# The abbreviated face is NOT a BSI designation: a BSI national annex is
# always "NA to BS …" / "NA to BS EN …", carrying the standard it annotates
# in `base`. The bare NA<n> spelling is the AIA metric-series National
# Aerospace Standard (pubid#936; "NA0008", "NA 0132", "NA0001-NA0006"),
# owned by the aia flavour — Pubid.parse already routed it there on the
# exact round trip. BSI now rejects it at parse (the #727 shape ruling).
RSpec.describe "Pubid::Bsi abbreviated national annex (pubid#951)" do
  describe "the bare NA token with a number is rejected at parse" do
    raising = [
      "NA0008",
      "NA 0008",
      "NA0001-NA0006",
      "NA 0132",
      "NA0132",
      # the wrappers around the same base-less annex reject too
      "NA0008 (all parts)",
      "NA 0008 Expert Commentary",
      "NA0008+A1:2012",
    ].freeze

    raising.each do |input|
      it "raises for #{input.inspect}" do
        expect { Pubid::Bsi.parse(input) }
          .to raise_error(Pubid::Errors::ParseError, /not a BSI designation/)
      end
    end

    it "reports the input and flavor on the synthetic raise" do
      expect { Pubid::Bsi.parse("NA0008") }
        .to raise_error(Pubid::Errors::ParseError) do |error|
          expect(error.input).to eq("NA0008")
          expect(error.flavor).to eq("bsi")
          expect(error.parse_failure_cause).to be_nil
        end
    end

    it "raises through the class-level entry point too" do
      expect { Pubid::Bsi::Identifier.parse("NA0008") }
        .to raise_error(Pubid::Errors::ParseError, /not a BSI designation/)
    end
  end

  describe "the abbreviated token is the AIA designation" do
    {
      "NA0008" => "NA0008",
      "NA 0008" => "NA 0008",
      "NA0001-NA0006" => "NA0001-NA0006",
    }.each do |input, render|
      it "parses #{input.inspect} as the AIA part standard" do
        id = Pubid::Aia.parse(input)
        expect(id).to be_a(Pubid::Aia::Identifiers::PartStandard)
        expect(id.series).to eq("NA")
        expect(id.to_s).to eq(render)

        # the render closure holds on the owning flavour
        expect(Pubid::Aia.parse(id.to_s).to_hash).to eq(id.to_hash)
      end
    end

    it "routes the bare NA spellings to the aia flavour" do
      expect(Pubid.parse("NA0008"))
        .to be_a(Pubid::Aia::Identifiers::PartStandard)
      expect(Pubid.parse("NA 0008"))
        .to be_a(Pubid::Aia::Identifiers::PartStandard)
      expect(Pubid.parse("NA0001-NA0006"))
        .to be_a(Pubid::Aia::Identifiers::PartStandard)
    end
  end

  describe "the NA-to-BS national annex forms keep parsing" do
    {
      "NA to BS 0008" => "NA to BS 0008",
      "NA to BS EN 1991-1-1:2002" => "NA to BS EN 1991-1-1:2002",
      "NA+A1:2012 to BS EN 1991-1-1:2002" =>
        "NA+A1:2012 to BS EN 1991-1-1:2002",
    }.each do |input, render|
      it "parses #{input.inspect} as NationalAnnex with a base" do
        id = Pubid::Bsi.parse(input)
        expect(id).to be_a(Pubid::Bsi::Identifiers::NationalAnnex)
        expect(id.base).not_to be_nil
        expect(id.to_s).to eq(render)

        # the render closure holds on the kept forms
        expect(Pubid::Bsi.parse(render).to_hash).to eq(id.to_hash)
        expect(Pubid::Bsi::Identifier.from_hash(id.to_hash)).to eq(id)
      end
    end

    it "still routes NA to BS … to the bsi flavour" do
      expect(Pubid.parse("NA to BS 0008"))
        .to be_a(Pubid::Bsi::Identifiers::NationalAnnex)
    end
  end

  describe "a pre-#951 stored hash still deserializes (deliberate residue)" do
    # from_hash is the deserialization path: the base-less annex hash a
    # pre-#951 parse produced still builds and renders as it always did.
    # Parse rejects the shape — no new hash of this shape can be produced
    # by parsing.
    let(:id) do
      stored = {
        "_type" => "pubid:bsi:national-annex",
        "number" => "0008",
        "type" => { "name" => "National Annex", "abbr" => "NA",
                    "type_code" => "na" },
        "stage" => { "name" => "National Annex",
                     "stage_code" => "published",
                     "harmonized_stages" => %w[60.00 60.60],
                     "abbr" => "NA" },
        "typed_stage" => { "name" => "National Annex", "code" => "pubna",
                           "type_code" => "na",
                           "stage_code" => "published", "abbr" => ["NA"],
                           "harmonized_stages" => %w[60.00 60.60] },
      }
      Pubid::Bsi::Identifier.from_hash(stored)
    end

    it "builds the base-less annex and renders the historical face" do
      expect(id).to be_a(Pubid::Bsi::Identifiers::NationalAnnex)
      expect(id.base).to be_nil
      expect(id.to_s).to eq("NA to BS 0008")
    end
  end
end
