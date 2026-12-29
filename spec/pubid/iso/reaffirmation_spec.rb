# frozen_string_literal: true

require "spec_helper"

# The "(Rnn)" reaffirmation tail the BSI storefront prints on ISO
# designations (issue #918): "ISO 1628-5:1998 (R07)", with the edition
# before or after the marker ("ISO 10086-1:2000 (R05) Ed 1",
# "ISO 15605:2000 Ed 1 (R10)", "ISO/IEC GUIDE28:2004 (R10)Ed 2").
RSpec.describe "ISO reaffirmation marker (Rnn)" do
  # The 14 catalogue rows (BSI storefront, publisher=ISO):
  # [input, class, reaffirmation digits, edition number, canonical to_s].
  rows = [
    ["ISO 10086-1:2000 (R05) Ed 1", "InternationalStandard", "05", "1",
     "ISO 10086-1:2000 (R05)"],
    ["ISO 10303-44:2000 (R05) Ed 2", "InternationalStandard", "05", "2",
     "ISO 10303-44:2000 (R05)"],
    ["ISO 15605:2000 Ed 1 (R10)", "InternationalStandard", "10", "1",
     "ISO 15605:2000 (R10)"],
    ["ISO 1628-5:1998 (R07)", "InternationalStandard", "07", nil,
     "ISO 1628-5:1998 (R07)"],
    ["ISO 5667-7:1993 (R04)", "InternationalStandard", "04", nil,
     "ISO 5667-7:1993 (R04)"],
    ["ISO 5667-8:1993 (R04)", "InternationalStandard", "04", nil,
     "ISO 5667-8:1993 (R04)"],
    ["ISO 5667-9:1992 (R08)", "InternationalStandard", "08", nil,
     "ISO 5667-9:1992 (R08)"],
    ["ISO 5815-1:2003 (R08) Ed 1", "InternationalStandard", "08", "1",
     "ISO 5815-1:2003 (R08)"],
    ["ISO 5815-2:2003 (R08) Ed 1", "InternationalStandard", "08", "1",
     "ISO 5815-2:2003 (R08)"],
    ["ISO 5963:1985 (R07)", "InternationalStandard", "07", nil,
     "ISO 5963:1985 (R07)"],
    ["ISO 7704:1985 (R15)", "InternationalStandard", "15", nil,
     "ISO 7704:1985 (R15)"],
    ["ISO GUIDE 27:1983 (R10)", "Guide", "10", nil,
     "ISO Guide 27:1983 (R10)"],
    ["ISO/IEC GUIDE 23:1982 (R10)", "Guide", "10", nil,
     "ISO/IEC Guide 23:1982 (R10)"],
    ["ISO/IEC GUIDE28:2004 (R10)Ed 2", "Guide", "10", "2",
     "ISO/IEC Guide 28:2004 (R10)"],
  ]

  rows.each do |input, klass, digits, edition, canonical|
    describe input do
      let(:id) { Pubid::Iso.parse(input) }

      it "parses as a #{klass} with the printed digits #{digits.inspect}" do
        expect(id.class.name.split("::").last).to eq(klass)
        expect(id.reaffirmation_year).to eq(digits)
        expect(id.edition&.number).to eq(edition)
      end

      it "renders the canonical face #{canonical.inspect}" do
        expect(id.to_s).to eq(canonical)
      end

      it "serializes the marker and round-trips by from_hash" do
        expect(id.to_hash["reaffirmation_year"]).to eq(digits)

        back = Pubid::Iso::Identifier.from_hash(id.to_hash)
        expect(back).to eq(id)
        expect(back.to_hash).to eq(id.to_hash)
      end

      it "emits a pubid-scheme URN that round-trips by to_hash" do
        urn = id.to_pubid_urn
        expect(urn).to include("reaffirm-#{digits}")

        back = Pubid.parse_urn(urn)
        expect(back.to_hash).to eq(id.to_hash)
        expect(back.to_s).to eq(id.to_s)
      end
    end
  end

  it "parses through Pubid.parse prefix routing" do
    id = Pubid.parse("ISO 1628-5:1998 (R07)")
    expect(id).to be_a(Pubid::Iso::Identifiers::InternationalStandard)
    expect(id.to_s).to eq("ISO 1628-5:1998 (R07)")
  end

  it "parses through the class entry point" do
    expect(Pubid::Iso::Identifier.parse("ISO 1628-5:1998 (R07)").to_hash)
      .to eq(Pubid::Iso.parse("ISO 1628-5:1998 (R07)").to_hash)
  end

  it "keeps the edition before and after the marker as one identity" do
    before_marker = Pubid::Iso.parse("ISO 10086-1:2000 (R05) Ed 1")
    after_marker = Pubid::Iso.parse("ISO 10086-1:2000 Ed 1 (R05)")
    glued = Pubid::Iso.parse("ISO/IEC GUIDE28:2004 (R10)Ed 2")
    spaced = Pubid::Iso.parse("ISO/IEC GUIDE 28:2004 (R10) ED 2")

    expect(after_marker).to eq(before_marker)
    expect(spaced).to eq(glued)
    # The edition spelling stays a facet of to_hash (issue #656) while the
    # two spellings are one document to `==`.
    expect(glued.reaffirmation_year).to eq(spaced.reaffirmation_year)
  end

  it "is identity-bearing: a reaffirmed document is not its bare twin" do
    reaffirmed = Pubid::Iso.parse("ISO 1628-5:1998 (R07)")
    bare = Pubid::Iso.parse("ISO 1628-5:1998")

    expect(reaffirmed).not_to eq(bare)
    expect(reaffirmed.to_hash).not_to eq(bare.to_hash)
    expect(bare.reaffirmation_year).to be_nil
  end

  it "renders the marker before the edition when with_edition is asked" do
    id = Pubid::Iso.parse("ISO 10086-1:2000 (R05) Ed 1")
    expect(id.to_s(with_edition: true)).to eq("ISO 10086-1:2000 (R05) ED1")
    expect(Pubid::Iso.parse(id.to_s(with_edition: true))).to eq(id)
  end

  it "clears the marker with the year on exclude(:year)" do
    id = Pubid::Iso.parse("ISO 1628-5:1998 (R07)")
    expect(id.exclude(:year).reaffirmation_year).to be_nil
  end

  it "keeps the marker on exclude(:date)" do
    id = Pubid::Iso.parse("ISO 1628-5:1998 (R07)")
    expect(id.exclude(:date).reaffirmation_year).to eq("07")
  end

  it "leaves the official RFC 5141-bis URN as the base document's" do
    expect(Pubid::Iso.parse("ISO 1628-5:1998 (R07)").to_urn)
      .to eq(Pubid::Iso.parse("ISO 1628-5:1998").to_urn)
  end

  it "pins the pubid-scheme URN atom" do
    expect(Pubid::Iso.parse("ISO 1628-5:1998 (R07)").to_pubid_urn)
      .to eq("urn:pubid:iso:is:1628:part-5:year-1998:reaffirm-07")
  end

  it "accepts a four-digit reaffirmation year" do
    id = Pubid::Iso.parse("ISO 1628-5:1998 (R2007)")
    expect(id.reaffirmation_year).to eq("2007")
    expect(id.to_s).to eq("ISO 1628-5:1998 (R2007)")
  end
end
