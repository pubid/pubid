# frozen_string_literal: true

require "spec_helper"

# pubid#963: the adopted-project corrigendum spellings
# ("IEEE Unapproved Draft Std P802.3-2008 (P802.3bb)/Cor 1/D1.1, Jan 2009")
# are corrigenda — IEEE's own title names the document Corrigendum 1. The
# raw spelling and its rendered face must both parse to the same Corrigendum
# in one parse: the render puts the corrigendum suffix after the base's
# parenthetical ("… (IEEE P802.3bb)/Cor. 1"), a shape the PreParser used to
# read as an adoption and drop the suffix from.
RSpec.describe "IEEE corrigendum on a parenthetical-tagged base (pubid#963)" do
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

      it "keeps the corrigendum layer in the parse" do
        expect(id).to be_a(Pubid::Ieee::Identifiers::Corrigendum)
        expect(id.number).to eq("1")
        expect(id.base).to be_a(Pubid::Ieee::Identifiers::Standard)
        expect(id.base.parenthetical_content).to eq("IEEE P802.3bb")
        expect(id.base.to_hash["draft"]).to eq(expected[:draft])
      end

      it "renders the corrigendum with /Cor. 1" do
        expect(id.to_s).to eq(expected[:human])
      end

      it "re-parses its own render to the same corrigendum" do
        reparsed = Pubid::Ieee.parse(expected[:human])
        expect(reparsed).to be_a(Pubid::Ieee::Identifiers::Corrigendum)
        expect(reparsed.to_hash).to eq(id.to_hash)
        expect(reparsed.to_s).to eq(expected[:human])
      end

      it "round-trips the hash" do
        expect(Pubid::Ieee::Identifier.from_hash(id.to_hash).to_hash)
          .to eq(id.to_hash)
      end
    end
  end

  # The exact rendered spelling the issue reports (2.0.102's output). In
  # 2.0.102 its re-parse took the adoption route and dropped "/Cor. 1".
  describe "the reported render" do
    let(:render) do
      "IEEE Unapproved P802.3-2008/D2.0-2009-07 (IEEE P802.3bb)/Cor. 1"
    end

    it "parses as a Corrigendum, not an AdoptedStandard" do
      id = Pubid::Ieee.parse(render)
      expect(id).to be_a(Pubid::Ieee::Identifiers::Corrigendum)
      expect(id.to_s).to eq(render)
    end
  end
end
