# frozen_string_literal: true

require "spec_helper"

# Text after an IEEE adoption parenthetical used to be discarded without an
# error: the adoption split kept only the text before the first "(" and the
# first parenthetical (pubid#981). The trailing redline marker disappeared
# (collapsing the redline onto the standard in an index), the "(Revision of
# …)" relationship disappeared, and junk like "/FOO" was silently dropped.
RSpec.describe "IEEE adoption parenthetical tails (pubid#981)" do
  subject(:klass) { Pubid::Ieee::Identifier }

  let(:adopted) { Pubid::Ieee::Identifiers::AdoptedStandard }

  describe "a trailing Redline marker" do
    let(:input) do
      "IEEE Std C37.111-2013 (IEC 60255-24 Edition 2.0 2013-04) - Redline"
    end

    it "keeps the marker on the AdoptedStandard result" do
      id = klass.parse(input)
      expect(id).to be_a(adopted)
      expect(id.redline).to be(true)
      expect(id.to_hash["redline"]).to be(true)
    end

    it "renders the marker and keeps the identifier distinct from the base" do
      id = klass.parse(input)
      base = klass.parse("IEEE Std C37.111-2013 (IEC 60255-24 Edition 2.0 2013-04)")
      expect(id.to_s).to eq("IEEE Std C37.111-2013 (IEC 60255-24:2013-04 ED2.0) - Redline")
      expect(id.to_urn).to eq("urn:ieee:ieee:C37.111:2013:redline")
      expect(id).not_to eq(base)
      expect(id.to_hash).not_to eq(base.to_hash)
    end

    it "round-trips through to_hash/from_hash and re-parses to itself" do
      id = klass.parse(input)
      expect(klass.from_hash(id.to_hash).to_hash).to eq(id.to_hash)
      expect(klass.parse(id.to_s)).to eq(id)
    end

    it "accepts the unglued Redline spelling too" do
      id = klass.parse("IEEE Std C37.111-2013 (IEC 60255-24 Edition 2.0 2013-04) Redline")
      expect(id.redline).to be(true)
      expect(id.to_s).to end_with(" - Redline")
    end
  end

  describe "a trailing (Revision of …) relationship" do
    let(:input) do
      "IEEE Std 588-1976 (ANSI C37.86-1975) " \
        "(Revision of IEEE Std 288-1969 and IEEE Std 328-1971)"
    end

    it "keeps the relationship on the AdoptedStandard result" do
      id = klass.parse(input)
      expect(id).to be_a(adopted)
      expect(id.relationships.map(&:relationship_type)).to eq(["revision_of"])
      expect(id.to_hash["relationships"])
        .to eq([{ "relationship_type" => "revision_of" }])
    end

    it "derives the graph edges with both revised targets" do
      id = klass.parse(input)
      edge = id.to_hash["relations"].first
      expect(edge["type"]).to eq("revises")
      expect(edge["targets"].map { |t| t["number"] }).to eq(%w[288 328])
    end

    it "carries the relationship in the URN and keeps the human render" do
      id = klass.parse(input)
      expect(id.to_s).to eq("IEEE Std 588-1976 (ANSI C37.86-1975)")
      expect(id.to_urn).to eq(
        "urn:ieee:ieee:588:1976:rel.Revision of IEEE Std 288-1969 and IEEE Std 328-1971",
      )
    end

    it "round-trips through to_hash/from_hash" do
      id = klass.parse(input)
      expect(klass.from_hash(id.to_hash).to_hash).to eq(id.to_hash)
    end

    it "is distinct from the plain adoption without the relationship" do
      with_relation = klass.parse(input)
      plain = klass.parse("IEEE Std 588-1976 (ANSI C37.86-1975)")
      expect(with_relation).not_to eq(plain)
      expect(with_relation.to_hash).not_to eq(plain.to_hash)
    end

    it "models a (Revision to …) tail as revision_of" do
      id = klass.parse("IEEE Std 588-1976 (ANSI C37.86-1975) (Revision to IEEE Std 288-1969)")
      expect(id).to be_a(adopted)
      expect(id.revision_of.to_s).to eq("IEEE Std 288-1969")
      expect(id.to_urn).to eq("urn:ieee:ieee:588:1976:revof.IEEE Std 288-1969")
    end

    it "keeps a trailing relationship together with a Redline marker" do
      id = klass.parse("IEEE Std 588-1976 (ANSI C37.86-1975) " \
                       "(Revision of IEEE Std 288-1969) - Redline")
      expect(id.redline).to be(true)
      expect(id.relationships.map(&:relationship_type)).to eq(["revision_of"])
      expect(id.to_s).to eq("IEEE Std 588-1976 (ANSI C37.86-1975) - Redline")
    end
  end

  describe "a trailing printed parenthetical" do
    it "keeps the parenthetical content and renders it back" do
      id = klass.parse("IEEE Std 588-1976 (ANSI C37.86-1975) (IPCEA P46-426)")
      expect(id).to be_a(adopted)
      expect(id.parenthetical_content).to eq("IPCEA P46-426")
      expect(id.to_s).to eq("IEEE Std 588-1976 (ANSI C37.86-1975) (IPCEA P46-426)")
      expect(klass.parse(id.to_s)).to eq(id)
    end
  end

  describe "unreadable trailing text" do
    [
      "IEEE Unapproved P802.3-2008/D2.0-2009-07 (IEEE P802.3bb)/FOO",
      "IEEE Std 588-1976 (ANSI C37.86-1975)/FOO",
    ].each do |input|
      it "raises ParseError for #{input.inspect}" do
        expect { klass.parse(input) }.to raise_error(Pubid::Errors::ParseError)
      end
    end
  end

  describe "PreParser tail classification" do
    it "records the redline flag on the adoption result metadata" do
      result = Pubid::Ieee::PreParser.preprocess(
        "IEEE Std C37.111-2013 (IEC 60255-24 Edition 2.0 2013-04) - Redline",
      )
      expect(result.dispatch).to eq(:adopted)
      expect(result.metadata[:redline]).to be(true)
    end

    it "records the trailing parenthetical on the adoption result metadata" do
      result = Pubid::Ieee::PreParser.preprocess(
        "IEEE Std 588-1976 (ANSI C37.86-1975) (Revision of IEEE Std 288-1969)",
      )
      expect(result.dispatch).to eq(:adopted)
      expect(result.metadata[:trailing_parenthetical])
        .to eq("(Revision of IEEE Std 288-1969)")
    end

    it "refuses the adoption dispatch for an unreadable tail" do
      result = Pubid::Ieee::PreParser.preprocess(
        "IEEE Unapproved P802.3-2008/D2.0-2009-07 (IEEE P802.3bb)/FOO",
      )
      expect(result.dispatch).not_to eq(:adopted)
    end
  end
end
