# frozen_string_literal: true

require "spec_helper"

# The THIRD supplement layer (pubid-grammar#187): the letter-coded fragment
# of an amendment + corrigendum stack ("IEC 60335-2-27/AMD2/COR1/FRAGF
# ED5"). The grammar binds the layer under the supp3_* wire keys, and the
# builder peels them the way it peels supp2_*, one wrapper further out.
RSpec.describe "IEC third supplement layer" do
  def parse(str)
    Pubid::Iec.parse(str)
  end

  describe "IEC 60335-2-27/AMD2/COR1/FRAGF ED5" do
    let(:id) { parse("IEC 60335-2-27/AMD2/COR1/FRAGF ED5") }

    it "builds a fragment over the corrigendum chain" do
      expect(id).to be_a(Pubid::Iec::Identifiers::FragmentIdentifier)
      # the fragment's own layer: the FRAG token and its letter code
      expect(id.fragment_number).to eq("F")
      expect(id.typed_stage.abbr.map(&:to_s)).to eq(["FRAG"])
      # the wrapped chain: corrigendum 1 over amendment 2 over the base
      # designation (60335 part 2, subpart 27)
      expect(id.base).to be_a(Pubid::Iec::Identifiers::Corrigendum)
      expect(id.base.number).to eq("1")
      expect(id.base.base).to be_a(Pubid::Iec::Identifiers::Amendment)
      expect(id.base.base.number).to eq("2")
      base = id.base.base.base
      expect(base).to be_a(Pubid::Iec::Identifiers::InternationalStandard)
      expect(base.number).to eq("60335")
      expect(base.part).to eq("2")
      expect(base.subpart).to eq("27")
    end

    it "holds the layer's own edition" do
      expect(id.edition.number).to eq("5")
    end

    it "renders the input back byte-identically" do
      expect(id.to_s).to eq("IEC 60335-2-27/AMD2/COR1/FRAGF ED5")
    end

    it "re-parses its own rendering to an equal identifier" do
      expect(parse(id.to_s)).to eq(id)
    end

    it "round-trips through from_hash" do
      back = Pubid::Iec::Identifier.from_hash(id.to_hash)
      expect(back).to eq(id)
      expect(back.to_hash).to eq(id.to_hash)
    end

    it "carries the base designation into the official URN" do
      expect(id.to_urn)
        .to eq("urn:iec:std:iec:60335-2-27:::ed-5:::amd:2:::cor:1:")
    end
  end

  describe "IEC 60335-2-27/AMD2/COR2/FRAGF ED5" do
    it "peels the second corrigendum onto the same chain" do
      id = parse("IEC 60335-2-27/AMD2/COR2/FRAGF ED5")

      expect(id.base.number).to eq("2")
      expect(id.to_s).to eq("IEC 60335-2-27/AMD2/COR2/FRAGF ED5")
      expect(parse(id.to_s)).to eq(id)
    end
  end

  describe "the fragment notation" do
    # The corrigendum-fragment face prints FRAGC only for the NUMBERED
    # fragment of a corrigendum: a letter-coded designation is the FRAG face
    # its token declares, whatever the base's class. The old base-class test
    # printed the unparseable "FRAGCF" for the third layer.
    it "prints FRAG for a letter code on a corrigendum base" do
      expect(parse("IEC 60335-2-27/AMD2/COR1/FRAGF ED5").to_s)
        .to eq("IEC 60335-2-27/AMD2/COR1/FRAGF ED5")
    end

    it "keeps the FRAGC face for the numbered corrigendum fragment" do
      expect(parse("IEC 60050-191/COR1/FRAGC1").to_s)
        .to eq("IEC 60050-191/COR1/FRAGC1")
      expect(parse("IEC 60050-802/COR1/FRAGC1 ED1").to_s)
        .to eq("IEC 60050-802/COR1/FRAGC1 ED1")
    end

    it "keeps the FRAG face for a letter code on an amendment base" do
      expect(parse("IEC 60050-191/AMD1/FRAG1 ED1").to_s)
        .to eq("IEC 60050-191/AMD1/FRAG1 ED1")
      expect(parse("IEC 61158-5-11/FRAGF ED1").to_s)
        .to eq("IEC 61158-5-11/FRAGF ED1")
    end
  end
end
