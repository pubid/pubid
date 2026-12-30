# frozen_string_literal: true

require "spec_helper"

# The typed relation edge (issue #806): construction, the face-to-edge
# vocabulary, and the derivation rules that keep junk out of the wire.
RSpec.describe Pubid::Components::Relation do
  describe "vocabulary" do
    it "carries the four canonical verbs of the issue" do
      expect(described_class::VALID_TYPES)
        .to include("supersedes", "amends", "consolidates", "revises")
    end

    it "carries every attested relationship type verbatim" do
      expect(described_class::VALID_TYPES)
        .to include(*Pubid::Components::Relationship::VALID_TYPES)
    end

    it "maps the three faces the issue renames" do
      expect(described_class::FACE_TYPES).to eq(
        "supersedes" => "supersedes",
        "revision_of" => "revises",
        "amendment_to" => "amends",
      )
    end

    it "refuses a type outside the vocabulary" do
      expect do
        described_class.new(type: "implies", 
                            targets: [Pubid::Iso.parse("ISO 1")])
      end.to raise_error(ArgumentError, /Invalid relation type: "implies"/)
    end

    it "refuses a target-less edge" do
      expect { described_class.new(type: "supersedes", targets: []) }
        .to raise_error(ArgumentError, /needs targets/)
    end

    it "accepts the lutaml under-construction state without values" do
      edge = described_class.new
      expect(edge.type).to be_nil
    end
  end

  describe "derivation" do
    def face(type, targets, **kwargs)
      Pubid::Ieee::Components::Relationship.new(
        relationship_type: type, related_identifiers: targets, **kwargs,
      )
    end

    it "maps a Supersedes face to a supersedes edge" do
      target = Pubid::Ieee.parse("IEEE Std 268-1976")
      edge = described_class.from_face(face("supersedes", [target]))

      expect(edge.type).to eq("supersedes")
      expect(edge.targets).to eq([target])
    end

    it "maps a Revision-of face to revises" do
      edge = described_class.from_face(
        face("revision_of", [Pubid::Ieee.parse("IEEE Std 1-1962")]),
      )
      expect(edge.type).to eq("revises")
    end

    it "maps an Amendment-to face to amends" do
      edge = described_class.from_face(
        face("amendment_to", [Pubid::Ieee.parse("IEEE Std 802.1Q-2014")]),
      )
      expect(edge.type).to eq("amends")
    end

    it "keeps an attested face type the issue does not rename verbatim" do
      edge = described_class.from_face(
        face("reaffirmation_of", [Pubid::Ieee.parse("ANSI N42.18-1980")]),
      )
      expect(edge.type).to eq("reaffirmation_of")
    end

    it "carries the as-amended-by clause of the face" do
      target = Pubid::Ieee.parse("IEEE Std 802.3-2018")
      amended = Pubid::Ieee.parse("IEEE Std 802.3ca-2020")
      edge = described_class.from_face(
        face("amendment_to", [target],
             intermediate_amendments: [amended],
             approved_amendments_flag: true),
      )

      expect(edge.intermediate_amendments).to eq([amended])
      expect(edge.approved_amendments_flag).to be(true)
      expect(edge.to_s)
        .to eq("amends IEEE Std 802.3-2018 as amended by " \
               "IEEE Std 802.3ca-2020 and its approved amendments")
    end

    it "yields no edge for a face the parser captured without targets" do
      expect(described_class.from_face(face("supersedes", nil))).to be_nil
    end

    it "drops the degraded stand-in a related-id list can carry" do
      stand_in = Pubid::Ieee::Identifier.new(
        parenthetical_content: "incorporating IEEE Std Qcd-2015",
      )
      target = Pubid::Ieee.parse("IEEE Std 802.1Q-2014")

      expect(described_class.from_face(
        face("revision_of", [target, stand_in]),
      ).targets).to eq([target])
    end

    it "drops a target that does not survive the wire collection cast" do
      target = Pubid::Ieee.parse("IEEE Std 802.1Q-2014")
      uncastable = Object.new
      allow(described_class).to receive(:castable?).and_return(true, false)

      expect(described_class.from_face(
        face("supersedes", [target, uncastable]),
      ).targets).to eq([target])
    end

    it "memoizes the wire verdict of a repeated target" do
      store = Pubid::RactorSupport.store(described_class)
      store[:castable_verdicts]&.clear
      first = Pubid::Ieee.parse("IEEE Std 802.1Q-2014")
      second = Pubid::Ieee.parse("IEEE Std 802.1Q-2014")
      expect(described_class.castable?(first)).to be(true)
      expect(described_class.castable?(second)).to be(true)
      expect(store[:castable_verdicts].size).to eq(1)
    end

    it "keeps the uncastable verdict for a target whose wire re-normalizes" do
      # publisher "ANSI" + copublisher ["IEEE"] normalizes to publisher
      # "ANSI/IEEE" through the wire, so the edge target is dropped.
      target = Pubid::Ieee.parse("ANSI/ IEEE Std 730")
      expect(described_class.from_face(face("revision_of", [target]))).to be_nil
      expect(described_class.castable?(target)).to be(false)
      expect(described_class.from_face(face("revision_of", [target]))).to be_nil
    end

    it "derives the direct supersedes attribute of a stored row" do
      edges = described_class.derive(
        supersedes: [Pubid::Ieee.parse("IEEE Std 268-1976")],
      )
      expect(edges.map(&:type)).to eq(["supersedes"])
    end

    it "derives the direct revision_of attribute as revises" do
      edges = described_class.derive(
        revision_of: Pubid::Ieee.parse("IEEE Std 1-1962"),
      )
      expect(edges.map(&:type)).to eq(["revises"])
    end

    it "merges identical edges" do
      target = Pubid::Ieee.parse("IEEE Std 268-1976")
      edges = described_class.derive(
        relationships: [face("supersedes", [target])],
        supersedes: [target],
      )
      expect(edges.size).to eq(1)
    end

    it "answers empty when nothing relation-bearing is present" do
      expect(described_class.derive({})).to eq([])
    end
  end

  describe "wire round trip" do
    it "restores the edge from its own hash" do
      edge = described_class.from_face(
        Pubid::Ieee::Components::Relationship.new(
          relationship_type: "amendment_to",
          related_identifiers: [Pubid::Ieee.parse("IEEE Std 802.3-2018")],
          intermediate_amendments: [Pubid::Ieee.parse("IEEE Std 802.3ca-2020")],
          approved_amendments_flag: true,
        ),
      )

      expect(described_class.from_hash(edge.to_hash)).to eq(edge)
    end

    it "round-trips a nested polymorphic target" do
      edge = described_class.new(
        type: "consolidates",
        targets: [Pubid::CenCenelec.parse("EN 196-3:2005")],
      )

      expect(described_class.from_hash(edge.to_hash)).to eq(edge)
    end
  end
end
