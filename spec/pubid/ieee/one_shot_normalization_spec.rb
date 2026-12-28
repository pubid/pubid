# frozen_string_literal: true

require "spec_helper"

# The three attested spellings that reached their canonical identity only in
# a second parse/render round (pubid#955). Each now normalizes in ONE parse,
# exactly as the corpus canonical row expects.
RSpec.describe "IEEE one-shot normalization (pubid#955)" do
  describe "an adopted-project corrigendum spelling" do
    {
      "IEEE Unapproved Draft Std P802.3-2008 (P802.3bb)/" \
      "Cor 1/D1.1, Jan 2009" => {
        human: "IEEE Unapproved P802.3-2008/D1.1-2009-01 (IEEE P802.3bb)",
        draft: "D1.1-2009-01",
      },
      "IEEE Unapproved Draft Std P802.3-2008 (P802.3bb)/" \
      "Cor 1/D2.0, Jul 2009" => {
        human: "IEEE Unapproved P802.3-2008/D2.0-2009-07 (IEEE P802.3bb)",
        draft: "D2.0-2009-07",
      },
    }.each do |spelling, expected|
      context "for #{spelling.inspect}" do
        let(:id) { Pubid::Ieee.parse(spelling) }

        it "builds the adopted-standard identity" do
          expect(id).to be_a(Pubid::Ieee::Identifiers::AdoptedStandard)
          expect(id.ieee_identifier).to be_a(Pubid::Ieee::Identifiers::Standard)
          expect(id.ieee_identifier.to_hash["draft"]).to eq(expected[:draft])
          expect(id.ieee_identifier.parenthetical_content).to be_nil
          expect(id.adopted_identifiers.first)
            .to be_a(Pubid::Ieee::Identifiers::ProjectDraftIdentifier)
          expect(id.adopted_identifiers.first.to_s).to eq("IEEE P802.3bb")
        end

        it "renders the canonical human in one parse" do
          expect(id.to_s).to eq(expected[:human])
          expect(id.to_urn).to eq("urn:ieee:ieee:P802.3:2008")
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
end
