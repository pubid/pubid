# frozen_string_literal: true

require "spec_helper"

# The BIPM standoc bibdata <structuredidentifier> carries four named
# components (issue #960):
#
#   <structuredidentifier>
#     <appendix>3</appendix>
#     <annexid>4</annexid>
#     <part>5</part>
#     <subpart>6</subpart>
#   </structuredidentifier>
#
# With the base docnumber "2" they compose the document identifier
# "BIPM 2-5-6 A3.4": part/subpart as dash forms of the number, appendix and
# annexid as the "A<n>.<m>" complement. This spec pins the lossless mapping
# between the bibdata element names and Pubid::Bipm::Identifier:
#
#   appendix -> appendix, annexid -> annex (alias #annexid), part -> part,
#   subpart -> subpart (the inherited :string attribute, mapped for BIPM).
RSpec.describe "Pubid::Bipm structured-identifier mapping" do
  let(:components) do
    { docnumber: "2", appendix: "3", annexid: "4", part: "5", subpart: "6" }
  end

  let(:composed) do
    Pubid::Bipm::Identifier.from_structured_identifier(**components)
  end

  describe ".from_structured_identifier" do
    it "composes the document identifier with dash-form parts" do
      expect(composed).to be_a(Pubid::Bipm::Identifiers::CommitteeDocument)
      expect(composed.to_s).to eq("BIPM 2-5-6 A3.4")
    end

    it "records every structured component explicitly" do
      expect(composed.number).to eq("2-5-6")
      expect(composed.appendix).to eq("3")
      expect(composed.annex).to eq("4")
      expect(composed.annexid).to eq("4")
      expect(composed.part).to eq("5")
      expect(composed.subpart).to eq("6")
    end

    it "accepts the remaining CommitteeDocument attributes as keywords" do
      id = Pubid::Bipm::Identifier.from_structured_identifier(
        docnumber: "112", appendix: "3", annexid: "5",
        group: "CIPM", type_code: "DECN", year: 2022, language: "F"
      )
      expect(id.to_s).to eq("CIPM DECN 112 A3.5 (2022, F)")
    end

    it "composes the same identifier the printed form parses to" do
      parsed = Pubid::Bipm.parse("CIPM DECN 112 A3.5 (2022, F)")
      built = Pubid::Bipm::Identifier.from_structured_identifier(
        docnumber: "112", appendix: "3", annexid: "5",
        group: "CIPM", type_code: "DECN", year: 2022, language: "F"
      )
      expect(built).to eq(parsed)
      expect(built.to_hash).to eq(parsed.to_hash)
    end

    it "leaves part and subpart nil when the components omit them" do
      id = Pubid::Bipm::Identifier.from_structured_identifier(
        docnumber: "112", appendix: "3", annexid: "5",
        group: "CIPM", type_code: "DECN"
      )
      expect(id.number).to eq("112")
      expect(id.part).to be_nil
      expect(id.subpart).to be_nil
    end
  end

  describe "#structured_identifier" do
    it "reads the four components back without loss" do
      expect(composed.structured_identifier).to eq(components)
    end

    it "reads the appendix/annex complement off a parsed committee document" do
      id = Pubid::Bipm.parse("CIPM DECN 112 A3.5 (2022, F)")
      expect(id.structured_identifier)
        .to eq(docnumber: "112", appendix: "3", annexid: "5")
    end

    it "keeps a hyphenated document number whole when no part is recorded" do
      # A hyphenated BIPM number such as "101-1" is ONE document number, not
      # part 1 of 101; the printed form never records part or subpart, so the
      # docnumber reads back as the whole number.
      id = Pubid::Bipm.parse("CIPM DECN 101-1 (2012)")
      expect(id.structured_identifier).to eq(docnumber: "101-1")
    end

    it "reads a part-numbered dash form as the docnumber when unrecorded" do
      id = Pubid::Bipm.parse("CIPM DECN 111-10-2 (2022, F)")
      expect(id.number).to eq("111-10-2")
      expect(id.structured_identifier).to eq(docnumber: "111-10-2")
    end

    it "strips only the recorded part/subpart suffix" do
      id = Pubid::Bipm::Identifier.from_structured_identifier(
        docnumber: "111-10",
        part: "2",
        group: "CIPM",
        type_code: "DECN",
      )
      expect(id.number).to eq("111-10-2")
      expect(id.structured_identifier)
        .to eq(docnumber: "111-10", part: "2")
    end
  end

  describe "the annexid spelling of annex" do
    it "reads the annex attribute" do
      id = Pubid::Bipm.parse("CIPM DECN 112 A3.5 (2022, F)")
      expect(id.annex).to eq("5")
      expect(id.annexid).to eq("5")
    end

    it "writes the annex attribute" do
      id = Pubid::Bipm.parse("CIPM DECN 112 A3 (2022, F)")
      id.annexid = "4"
      expect(id.annex).to eq("4")
      expect(id.to_s).to eq("CIPM DECN 112 A3.4 (2022, F)")
    end

    it "accepts the bibdata keyword in the constructor" do
      id = Pubid::Bipm::Identifiers::CommitteeDocument.new(
        group: "CIPM",
        type_code: "DECN",
        number: "112",
        annexid: "5",
      )
      expect(id.annex).to eq("5")
      expect(id.to_hash["annex"]).to eq("5")
      expect(id.to_hash).not_to have_key("annexid")
    end

    it "keeps refusing an unknown key" do
      expect do
        Pubid::Bipm::Identifiers::CommitteeDocument.new(
          group: "CIPM",
          type_code: "DECN",
          number: "112",
          annex_id: "5",
        )
      end.to raise_error(ArgumentError, /annex_id/)
    end
  end

  describe "serialization of the structured components" do
    it "serializes subpart when set (and only then)" do
      expect(composed.to_hash["subpart"]).to eq("6")
      expect(Pubid::Bipm.parse("CIPM DECN 111-10-2 (2022, F)").to_hash)
        .not_to have_key("subpart")
    end

    it "keeps the serialized shape of a parsed identifier stable" do
      hash = Pubid::Bipm.parse("CIPM DECN 111-10-2 (2022, F)").to_hash
      expect(hash.keys).to contain_exactly(
        "_type", "group", "type_code", "number", "year", "language"
      )
    end

    it "round-trips from_hash(to_hash) for a structured-identifier id" do
      hash = composed.to_hash
      restored = Pubid::Bipm::Identifier.from_hash(hash)
      expect(restored.to_hash).to eq(hash)
      expect(restored.to_s).to eq(composed.to_s)
      expect(restored.structured_identifier).to eq(components)
    end

    it "places the subpart key in the pubid-scheme URN" do
      urn = composed.to_pubid_urn
      expect(urn).to include("part-5")
      expect(urn).to include("subpart-6")
      expect(Pubid.parse_urn(urn).to_hash).to eq(composed.to_hash)
    end

    it "emits no subpart atom for a parsed identifier" do
      urn = Pubid::Bipm.parse("CIPM DECN 112 A3.5 (2022, F)").to_pubid_urn
      expect(urn).not_to include("subpart")
    end
  end
end
