# frozen_string_literal: true

require "spec_helper"

# The three attested spellings that reached their canonical identity only in
# a second parse/render round (pubid#955). Each now normalizes in ONE parse,
# exactly as the corpus canonical row expects. (The two `(P802.3bb)` rows are
# corrigenda — pubid#963 reversed the brief adopted-standard reading: the
# document is IEEE's Corrigendum 1 and its render re-parses to the same
# Corrigendum.)
RSpec.describe "IEEE one-shot normalization (pubid#955)" do
  describe "a parenthetical-project corrigendum spelling" do
    {
      "IEEE Unapproved Draft Std P802.3-2008 (P802.3bb)/" \
      "Cor 1/D1.1, Jan 2009" => {
        human: "IEEE Unapproved P802.3-2008/D1.1-2009-01 " \
               "(IEEE P802.3bb)/Cor. 1",
        draft: "D1.1-2009-01",
      },
      "IEEE Unapproved Draft Std P802.3-2008 (P802.3bb)/" \
      "Cor 1/D2.0, Jul 2009" => {
        human: "IEEE Unapproved P802.3-2008/D2.0-2009-07 " \
               "(IEEE P802.3bb)/Cor. 1",
        draft: "D2.0-2009-07",
      },
    }.each do |spelling, expected|
      context "for #{spelling.inspect}" do
        let(:id) { Pubid::Ieee.parse(spelling) }

        it "builds the corrigendum identity" do
          expect(id).to be_a(Pubid::Ieee::Identifiers::Corrigendum)
          expect(id.number).to eq("1")
          expect(id.base).to be_a(Pubid::Ieee::Identifiers::Standard)
          expect(id.base.to_hash["draft"]).to eq(expected[:draft])
          expect(id.base.parenthetical_content).to eq("IEEE P802.3bb")
        end

        it "renders the canonical human in one parse" do
          expect(id.to_s).to eq(expected[:human])
          expect(id.to_urn).to eq("urn:ieee:ieee:2008")
        end

        it "equals the canonical human's identity" do
          expect(id.to_hash).to eq(Pubid::Ieee.parse(expected[:human]).to_hash)
        end

        it "round-trips through to_hash" do
          expect(Pubid::Ieee::Identifier.from_hash(id.to_hash).to_hash)
            .to eq(id.to_hash)
        end
      end
    end
  end

  describe "the glued WD iteration tail" do
    let(:spelling) { "ISO/IEC/IEEE P42010.WD4:2019(E)" }
    let(:canonical) { "ISO/IEC/IEEE Draft P42010/D4, 2019" }
    let(:id) { Pubid::Ieee.parse(spelling) }

    it "folds the year into the draft designator" do
      expect(id).to be_a(Pubid::Ieee::Identifiers::ProjectDraftIdentifier)
      expect(id.to_hash).to eq(
        "_type" => "pubid:ieee:project-draft-identifier",
        "number" => "42010",
        "publisher" => "ISO",
        "copublisher" => %w[IEC IEEE],
        "draft" => "D4, 2019",
        "project_marker" => true,
      )
    end

    it "renders the canonical human in one parse" do
      expect(id.to_s).to eq(canonical)
      expect(id.to_urn).to eq("urn:ieee:iso-iec-ieee:42010:draft./D4, 2019")
    end

    it "equals the canonical human's identity" do
      expect(id.to_hash).to eq(Pubid::Ieee.parse(canonical).to_hash)
    end
  end

  describe "the dotted-year joint draft aliases" do
    {
      "ISO/IEC/IEEE P23026.2013™/D2" =>
        ["ISO/IEC/IEEE Draft P23026™/D2, 2013",
         "urn:ieee:iso-iec-ieee:23026:draft./D2, 2013", "D2, 2013"],
      "ISO/IEC/IEEE P23026.2014™/D3" =>
        ["ISO/IEC/IEEE Draft P23026™/D3, 2014",
         "urn:ieee:iso-iec-ieee:23026:draft./D3, 2014", "D3, 2014"],
    }.each do |spelling, (canonical, urn, draft)|
      context "for #{spelling.inspect}" do
        let(:id) { Pubid::Ieee.parse(spelling) }

        it "folds the year into the draft designator" do
          expect(id).to be_a(Pubid::Ieee::Identifiers::ProjectDraftIdentifier)
          expect(id.to_hash).to eq(
            "_type" => "pubid:ieee:project-draft-identifier",
            "number" => "23026",
            "publisher" => "ISO",
            "copublisher" => %w[IEC IEEE],
            "draft" => draft,
            "trademark" => true,
            "project_marker" => true,
          )
        end

        it "renders the canonical human in one parse" do
          expect(id.to_s).to eq(canonical)
          expect(id.to_urn).to eq(urn)
        end

        it "equals the canonical human's identity" do
          expect(id.to_hash).to eq(Pubid::Ieee.parse(canonical).to_hash)
        end
      end
    end
  end

  describe "a single-publisher IEEE dotted-year draft" do
    let(:id) { Pubid::Ieee.parse("IEEE P802.3-2013/D2") }

    it "folds the year while keeping the type/stage columns" do
      expect(id.to_s).to eq("IEEE P802.3/D2, 2013")
      expect(id.to_urn).to eq("urn:ieee:ieee:p:802.3:draft./D2, 2013")
      expect(id.to_hash).to include(
        "draft" => "D2, 2013", "type" => "P", "stage" => "D2"
      )
      expect(id.to_hash).not_to have_key("year")
    end
  end
end
