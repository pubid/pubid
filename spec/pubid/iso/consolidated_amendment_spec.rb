# frozen_string_literal: true

require "spec_helper"

# The IEC consolidated amendment convention the BSI storefront prints on ISO
# designations (issue #918): "ISO 23233:2016+A1:2017". The model follows the
# IEC/BSI/CEN consolidated shape — members in `identifiers` (base document
# first, then the amendment layers), a `consolidates` edge,
# `drop_supplements` — and renders the IEC/ISO glued canonical "+AMD1:2017".
RSpec.describe "ISO consolidated amendment (+An:year)" do
  # The 6 pure-ISO rows of the BSI catalogue: [input, canonical render].
  rows = [
    ["ISO 10033-1:2011+A1:2024", "ISO 10033-1:2011+AMD1:2024"],
    ["ISO 13061-3:2014+A1:2017", "ISO 13061-3:2014+AMD1:2017"],
    ["ISO 23233:2016+A1:2017", "ISO 23233:2016+AMD1:2017"],
    ["ISO 24221:2024+A1:2026", "ISO 24221:2024+AMD1:2026"],
    ["ISO 4918:2016+A1:2018", "ISO 4918:2016+AMD1:2018"],
    ["ISO 30134-2:2016+A1:2018", "ISO 30134-2:2016+AMD1:2018"],
  ]

  rows.each do |input, canonical|
    describe input do
      let(:id) { Pubid::Iso.parse(input) }

      it "parses as a ConsolidatedIdentifier with two members" do
        expect(id).to be_a(Pubid::Iso::Identifiers::ConsolidatedIdentifier)
        base, amendment = id.identifiers
        expect(base).to be_a(Pubid::Iso::Identifiers::InternationalStandard)
        expect(amendment).to be_a(Pubid::Iso::Identifiers::Amendment)
        expect(amendment.number).to eq("1")
        expect(amendment.date.year).to eq(input[/\+A1:(\d{4})/, 1])
      end

      it "renders #{canonical.inspect}" do
        expect(id.to_s).to eq(canonical)
      end

      it "re-parses its own canonical face to the same identity" do
        expect(Pubid::Iso.parse(id.to_s)).to eq(id)
      end

      it "serializes the members and the consolidates edge" do
        hash = id.to_hash
        expect(hash["_type"]).to eq("pubid:iso:consolidated-identifier")
        expect(hash["identifiers"].size).to eq(2)
        expect(hash["identifiers"].first["_type"])
          .to eq("pubid:iso:international-standard")
        expect(hash["identifiers"].last).to include(
          "_type" => "pubid:iso:amendment", "number" => "1",
        )
        expect(hash["relations"]).to contain_exactly(
          include("type" => "consolidates"),
        )
      end

      it "does not leak the delegated base fields at the wrapper level" do
        hash = id.to_hash
        expect(hash.keys - %w[_type relations identifiers]).to be_empty
      end

      it "round-trips by to_hash / from_hash" do
        back = Pubid::Iso::Identifier.from_hash(id.to_hash)
        expect(back).to eq(id)
        expect(back.to_hash).to eq(id.to_hash)
      end

      it "emits a pubid-scheme URN that round-trips by to_hash" do
        urn = id.to_pubid_urn
        expect(urn).to start_with("urn:pubid:iso:consol:")
        expect(urn).to include("edges-consolidates-")
        expect(urn).to include("ids-")

        back = Pubid.parse_urn(urn)
        expect(back.to_hash).to eq(id.to_hash)
        expect(back.to_s).to eq(id.to_s)
      end
    end
  end

  it "pins the pubid-scheme URN of ISO 23233:2016+A1:2017" do
    expect(Pubid::Iso.parse("ISO 23233:2016+A1:2017").to_pubid_urn).to eq(
      "urn:pubid:iso:consol" \
      ":edges-consolidates-((iso:is:23233:year-2016))" \
      ":ids-(iso:is:23233:year-2016),(iso:amd:1:year-2017)",
    )
  end

  it "empties to the base document on drop_supplements" do
    id = Pubid::Iso.parse("ISO 23233:2016+A1:2017")
    expect(id.drop_supplements.to_s).to eq("ISO 23233:2016")
    expect(id.exclude(:amendment).to_s).to eq("ISO 23233:2016")
    expect(id.root.number).to eq("23233")
    expect(id.base_document.to_s).to eq("ISO 23233:2016")
  end

  it "keys the MR slug with plus, apart from the slash amendment" do
    consolidated = Pubid::Iso.parse("ISO 23233:2016+A1:2017")
    slash = Pubid::Iso.parse("ISO 23233:2016/Amd 1:2017")

    expect(consolidated.to_mr_string).to eq("iso.23233.2016_plus-amd.1.2017")
    expect(slash.to_mr_string).to eq("iso.23233.2016_amd.1.2017")
  end

  it "emits the official urn:iso:std: URN of the amendment chain" do
    expect(Pubid::Iso.parse("ISO 23233:2016+A1:2017").to_urn)
      .to eq("urn:iso:std:iso:23233:amd:1:2017:v1")
  end

  it "builds the same identity from the constructor path" do
    built = Pubid::Iso::Identifiers::ConsolidatedIdentifier.new(
      identifiers: [
        Pubid::Iso.parse("ISO 23233:2016"),
        Pubid::Iso::Identifiers::Amendment.new(
          number: "1", date: Pubid::Components::Date.new(year: "2017"),
        ),
      ],
    )

    expect(built).to eq(Pubid::Iso.parse("ISO 23233:2016+A1:2017"))
    expect(built.to_s).to eq("ISO 23233:2016+AMD1:2017")
  end

  it "parses the glued +AMD and multi-layer tails" do
    expect(Pubid::Iso.parse("ISO 23233:2016+AMD1:2017").to_s)
      .to eq("ISO 23233:2016+AMD1:2017")

    multi = Pubid::Iso.parse("ISO 23233:2016+A1:2017+A2:2018")
    expect(multi.to_s).to eq("ISO 23233:2016+AMD1:2017+AMD2:2018")
    expect(multi.identifiers.map { |m| [m.number, m.date&.year] })
      .to eq([["23233", "2016"], ["1", "2017"], ["2", "2018"]])
    expect(multi.to_urn)
      .to eq("urn:iso:std:iso:23233:amd:1:2017:v1:amd:2:2018:v1")
  end

  it "routes the pure-ISO rows through Pubid.parse" do
    id = Pubid.parse("ISO 23233:2016+A1:2017")
    expect(id).to be_a(Pubid::Iso::Identifiers::ConsolidatedIdentifier)
    expect(id.to_s).to eq("ISO 23233:2016+AMD1:2017")
  end

  # The 44 ISO/IEC joint rows also read through the ISO flavor now; the
  # prefix router keeps handing them to IEC (its parse was already there).
  it "reads the ISO/IEC joint rows through Pubid::Iso.parse too" do
    id = Pubid::Iso.parse("ISO/IEC 23090-18:2024+A1:2024")
    expect(id).to be_a(Pubid::Iso::Identifiers::ConsolidatedIdentifier)
    expect(id.to_s).to eq("ISO/IEC 23090-18:2024+AMD1:2024")
    expect(id.identifiers.first.copublishers.map(&:to_s)).to eq(["IEC"])
  end

  it "keeps Pubid.parse routing the ISO/IEC joint rows to IEC" do
    expect(Pubid.parse("ISO/IEC 23090-18:2024+A1:2024"))
      .to be_a(Pubid::Iec::Identifiers::ConsolidatedIdentifier)
  end
end
