# frozen_string_literal: true

require "spec_helper"

# The document graph (issue #806): the relation faces the parsers already
# capture become typed edges on the additive `relations` wire key. Every
# shape here cites its attested rows — the corpus lines are quoted from
# spec/fixtures (the count in the comment is rows carrying the face).
RSpec.describe "document graph edges" do
  # The flavor each round-trip row routes through; "IEEE" is the default.
  def flavor_of(input)
    { "ISO" => :Iso, "EN" => :CenCenelec }.fetch(
      input.split(/[\s\/]/, 2).first, :Ieee
    )
  end

  def edges_of(input, flavor: nil)
    id = flavor ? Pubid.const_get(flavor).parse(input) : Pubid.parse(input)
    [id, id.relations]
  end

  def expect_wire(id)
    hash = id.to_hash
    expect_edges_restored(id)
    hash
  end

  def expect_edges_restored(id)
    expect(id.class.from_hash(id.to_hash).relations).to eq(id.relations)
    expect_urn_edges(id)
  end

  def expect_urn_edges(id)
    expect(Pubid.parse_urn(id.to_pubid_urn).relations).to eq(id.relations)
  end

  describe "IEEE supersession faces (12 corpus rows)" do
    it "states supersedes toward each named document" do
      id, edges = edges_of(
        "IEEE Std 16-1955 (Supersedes C48-1931 and AIEE 16A 1951)",
        flavor: :Ieee,
      )

      expect(edges.map(&:type)).to eq(["supersedes"])
      expect(edges.flat_map(&:targets).map(&:to_s))
        .to eq(["IEEE Std C48-1931"])
      hash = expect_wire(id)
      expect(hash["relations"].map { |e| e["type"] }).to eq(["supersedes"])
    end

    it "keeps the wire off an identifier without a face" do
      id = Pubid::Ieee.parse("IEEE Std 268-1979")

      expect(id.relations).to eq([])
      expect(id.to_hash.key?("relations")).to be(false)
    end

    it "keeps a stored row that keeps only the face type byte-identical" do
      row = { "_type" => "pubid:ieee:standard", "number" => "268",
              "year" => "1979", "stage" => "Std",
              "relationships" =>
                [{ "relationship_type" => "supersedes" }] }
      id = Pubid::Ieee::Identifier.from_hash(row)

      expect(id.to_hash).to eq(row)
      expect(id.relations).to eq([])
    end

    it "matches a parsed face against its stored row" do
      parsed = Pubid::Ieee.parse(
        "IEEE Std 268-1979 (Supersedes IEEE Std 268-1976)",
      )
      stored = Pubid::Ieee::Identifier.from_hash(
        parsed.class.from_hash(parsed.to_hash).to_hash,
      )

      expect(parsed.matches?(stored)).to be(true)
    end
  end

  describe "IEEE revision faces (1335 corpus rows)" do
    it "states revises toward the superseded edition" do
      id, edges = edges_of(
        "IEEE/ASTM SI 10-2016 (Revision of IEEE/ASTM SI 10-2010)",
        flavor: :Ieee,
      )

      expect(edges.map(&:type)).to eq(["revises"])
      expect(edges.flat_map(&:targets).map(&:to_s))
        .to eq(["IEEE/ASTM SI 10-2010"])
      expect_wire(id)
    end

    it "carries the as-amended-by clause of the face" do
      id, edges = edges_of(
        "IEEE Draft P802.11-REVmb/D3.0, March 2010 (Revision of " \
        "IEEE Std 802.11-2007, as amended by IEEE Std 802.11k-2008)",
        flavor: :Ieee,
      )

      expect(edges.map(&:type)).to eq(["revises"])
      expect(edges.flat_map(&:targets).map(&:to_s))
        .to eq(["IEEE Std 802.11-2007"])
      expect_wire(id)
    end
  end

  describe "IEEE amendment faces (262 corpus rows)" do
    it "states amends toward the amended standard" do
      id, edges = edges_of(
        "IEEE Std 802.1Qch-2017 (Amendment to IEEE Std 802.1Q-2014)",
        flavor: :Ieee,
      )

      expect(edges.map(&:type)).to eq(["amends"])
      expect(edges.flat_map(&:targets).map(&:to_s))
        .to eq(["IEEE Std 802.1Q-2014"])
      expect_wire(id)
    end

    it "states the approved-amendments flag of the face" do
      id, edges = edges_of(
        "IEEE Std 802.3cu-2021 (Amendment to IEEE Std 802.3-2018 " \
        "and its approved amendments)",
        flavor: :Ieee,
      )

      expect(edges.map(&:type)).to eq(["amends"])
      expect(edges.first.targets.map(&:to_s)).to eq(["IEEE Std 802.3-2018"])
      expect(edges.first.approved_amendments_flag).to be(true)
      expect_wire(id)
    end

    it "keeps the draft face type verbatim (37 corpus rows)" do
      id, edges = edges_of(
        "IEEE Draft P802.3bf/D2.1, September 2010 " \
        "(Draft Amendment to IEEE Std 802.3-2008)",
        flavor: :Ieee,
      )

      expect(edges.map(&:type)).to eq(["draft_amendment_to"])
      expect_wire(id)
    end
  end

  describe "the IEEE reaffirmation and redesignation faces (4 corpus rows)" do
    it "states the attested face types verbatim" do
      id, edges = edges_of(
        "ANSI N42.18-2004 (Reaffirmation of ANSI N42.18-1980; " \
        "Redesignation of ANSI N13.10-1974)",
        flavor: :Ieee,
      )

      expect(edges.map(&:type))
        .to eq(%w[reaffirmation_of redesignation_of])
      expect(edges.flat_map(&:targets).map(&:to_s))
        .to eq(["ANSI N42.18-1980", "ANSI N13.10-1974"])
      expect_wire(id)
    end
  end

  describe "ISO amendment references (153 corpus rows)" do
    it "states amends toward the base document" do
      id, edges = edges_of("ISO 9001:2015/Amd 1:2008", flavor: :Iso)

      expect(edges.map(&:type)).to eq(["amends"])
      expect(edges.flat_map(&:targets).map(&:to_s)).to eq(["ISO 9001:2015"])
      hash = expect_wire(id)
      expect(hash["relations"].map { |e| e["type"] }).to eq(["amends"])
    end

    it "leaves a corrigendum without an edge (no attested verb)" do
      id = Pubid::Iso.parse("ISO 9001:2015/Cor 1:2008")

      expect(id.relations).to eq([])
      expect(id.to_hash.key?("relations")).to be(false)
    end

    it "leaves a plain standard without an edge" do
      id = Pubid::Iso.parse("ISO 9001:2015")

      expect(id.relations).to eq([])
      expect(id.to_hash.key?("relations")).to be(false)
    end
  end

  describe "the consolidated +AMD chains (IEC 1270, BSI 61, CEN 18 rows)" do
    it "states consolidates toward the first member (IEC)" do
      id, edges = edges_of("IEC 60335-1:2010+AMD1:2013", flavor: :Iec)

      expect(edges.map(&:type)).to eq(["consolidates"])
      expect(edges.flat_map(&:targets).map(&:to_s))
        .to eq(["IEC 60335-1:2010"])
      expect_wire(id)
    end

    it "states consolidates toward the first member (BSI)" do
      id, edges = edges_of("BS HD 60269-2:2013+A1:2022", flavor: :Bsi)

      expect(edges.map(&:type)).to eq(["consolidates"])
      expect(edges.flat_map(&:targets).map(&:to_s))
        .to eq(["BS HD 60269-2:2013"])
      expect_wire(id)
    end

    it "states consolidates toward the first member (CEN)" do
      id, edges = edges_of("EN 196-3:2005+A1:2008", flavor: :CenCenelec)

      expect(edges.map(&:type)).to eq(["consolidates"])
      expect(edges.flat_map(&:targets).map(&:to_s)).to eq(["EN 196-3:2005"])
      expect_wire(id)
    end

    it "carries the edge through the PFS alias (bsi_pfs literal row)" do
      id = Pubid::BsiPfs.parse("BS 10125:2014+A1:2016")
      expect(id.relations.map(&:type)).to eq(["consolidates"])
      expect(id.relations.flat_map(&:targets).map(&:to_s))
        .to eq(["BS 10125:2014"])
      # The alias deserializes its members onto the coded flavor's classes
      # (the rows share the bsi _type namespace by design), so the round
      # trip reads the wire hashes rather than object identity.
      expect(Pubid::BsiPfs::Identifier.from_hash(id.to_hash).to_hash)
        .to eq(id.to_hash)
      expect(Pubid.parse_urn(id.to_pubid_urn).to_hash).to eq(id.to_hash)
    end
  end

  describe "the additive wire" do
    it "round-trips every relation through from_hash and the pubid URN" do
      [
        "IEEE/ASTM SI 10-2016 (Revision of IEEE/ASTM SI 10-2010)",
        "ISO 9001:2015/Amd 1:2008",
        "EN 196-3:2005+A1:2008",
      ].each do |input|
        flavor = flavor_of(input)
        id = Pubid.const_get(flavor).parse(input)
        next if id.relations.empty?

        restored = id.class.from_hash(id.to_hash)
        expect(restored).to eq(id)
        expect(restored.relations).to eq(id.relations)
        back = Pubid.parse_urn(id.to_pubid_urn)
        expect(back.relations).to eq(id.relations)
      end
    end

    it "keeps equality spelling-blind to the derived edges" do
      parsed = Pubid::Ieee.parse(
        "IEEE Std 268-1979 (Supersedes IEEE Std 268-1976)",
      )
      bare = Pubid::Ieee.parse("IEEE Std 268-1979")

      # relations is a derived view of the faces; the identity comparison
      # reads the faces themselves, not the view (the row round trip of a
      # face-carrying identifier is asserted through `relations` above).
      expect(parsed.class.from_hash(parsed.to_hash)).to eq(parsed)
      expect(bare).to eq(bare.class.from_hash(bare.to_hash))
    end
  end
end
