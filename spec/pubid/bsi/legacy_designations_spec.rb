# frozen_string_literal: true

require "spec_helper"

# The legacy designations the withdrawn BSI catalogue prints, admitted by
# the widened grammar (pubid-grammar#187, relaton/relaton#45): the word-form
# group and part levels, the word-form part under a section, the widened
# bracket iteration, and the bundled list carrying its supplement.
RSpec.describe "BSI legacy catalogue designations" do
  describe "the word-form group level" do
    let(:group) { Pubid::Bsi.parse("BS 4727-1:Group 09:1991") }

    it "builds a British Standard with the group in the third-level slot" do
      expect(group).to be_a(Pubid::Bsi::Identifiers::BritishStandard)
      expect(group.number).to eq("4727")
      expect(group.part).to eq("1")
      expect(group.subpart).to eq("09")
      expect(group.date.year).to eq("1991")
    end

    it "renders the dash face of the third level" do
      expect(group.to_s).to eq("BS 4727-1-09:1991")
    end

    it "round-trips through from_hash" do
      back = Pubid.from_hash(group.to_hash)
      expect(back).to eq(group)
      expect(back.to_s).to eq("BS 4727-1-09:1991")
    end

    it "keeps the leading zero of the group id" do
      expect(Pubid::Bsi.parse("BS 4727-2:Group 15:1991").subpart).to eq("15")
      expect(Pubid::Bsi.parse("BS 4727-3:Group 01:1971").to_s)
        .to eq("BS 4727-3-01:1971")
    end
  end

  describe "the word-form part" do
    let(:worded) { Pubid::Bsi.parse("BS 5415:Part 1:1976") }
    let(:dashed) { Pubid::Bsi.parse("BS 5415-1:1976") }

    it "builds a British Standard carrying the part" do
      expect(worded).to be_a(Pubid::Bsi::Identifiers::BritishStandard)
      expect(worded.number).to eq("5415")
      expect(worded.part).to eq("1")
      expect(worded.date.year).to eq("1976")
    end

    it "is the same document as the dash spelling" do
      expect(worded).to eq(dashed)
    end

    it "renders the dash face" do
      expect(worded.to_s).to eq("BS 5415-1:1976")
    end

    it "keeps a letter ordinal and its case" do
      part_a8 = Pubid::Bsi.parse("BS 3900:Part A8:1976")
      expect(part_a8.part).to eq("A8")
      expect(part_a8.to_s).to eq("BS 3900-A8:1976")
      expect(part_a8).to eq(Pubid::Bsi.parse("BS 3900-A8:1976"))
    end

    it "round-trips through from_hash" do
      back = Pubid.from_hash(worded.to_hash)
      expect(back).to eq(worded)
      expect(back.to_s).to eq("BS 5415-1:1976")
    end
  end

  describe "the word-form part under a section" do
    let(:section) { Pubid::Bsi.parse("BS 142:Part 1:Section 1.4:1983") }

    it "builds a Section carrying its part" do
      expect(section).to be_a(Pubid::Bsi::Identifiers::Section)
      expect(section.number).to eq("142")
      expect(section.part).to eq("1")
      expect(section.section_id).to eq("1.4")
      expect(section.section_format).to eq("colon")
      expect(section.date.year).to eq("1983")
    end

    it "renders the printed face verbatim" do
      expect(section.to_s).to eq("BS 142:Part 1:Section 1.4:1983")
    end

    it "round-trips through from_hash" do
      back = Pubid.from_hash(section.to_hash)
      expect(back).to eq(section)
      expect(back.to_s).to eq("BS 142:Part 1:Section 1.4:1983")
    end

    it "reads a dotted section id under the part word" do
      dotted = Pubid::Bsi.parse("BS 3456:Part 102:Section 102.2:1987")
      expect(dotted.section_id).to eq("102.2")
      expect(dotted.to_s).to eq("BS 3456:Part 102:Section 102.2:1987")
    end
  end

  describe "the bracket iteration" do
    {
      "BS 1000[64]:1984" => "64",
      "BS 1000[633/635]:1985" => "633/635",
      "BS 1000[681.6]:1971" => "681.6",
      "BS 1000[65/651+657/659]:1991" => "65/651+657/659",
    }.each do |input, udc|
      it "keeps the bracketed UDC span of #{input.inspect}" do
        id = Pubid::Bsi.parse(input)
        expect(id).to be_a(Pubid::Bsi::Identifiers::BritishStandard)
        expect(id.iteration).to eq(udc)
        expect(id.to_s).to eq(input)
        expect(Pubid.from_hash(id.to_hash)).to eq(id)
      end
    end
  end

  describe "a bundled list with a trailing supplement" do
    let(:bundled) { Pubid::Bsi.parse("BS SP 139 and SP 140:1969+A2:2012") }

    it "wraps the bundle in a consolidated identifier" do
      expect(bundled).to be_a(Pubid::Bsi::Identifiers::ConsolidatedIdentifier)
      expect(bundled.identifiers.first)
        .to be_a(Pubid::Bsi::Identifiers::BundledIdentifier)
    end

    it "keeps the amendment as the supplement" do
      amendment = bundled.identifiers[1]
      expect(amendment).to be_a(Pubid::Bsi::Identifiers::Amendment)
      expect(amendment.number).to eq("2")
      expect(amendment.year).to eq("2012")
      expect(amendment.separator).to eq("+")
    end

    it "renders the printed face verbatim" do
      expect(bundled.to_s).to eq("BS SP 139 and SP 140:1969+A2:2012")
    end

    it "round-trips through from_hash" do
      back = Pubid.from_hash(bundled.to_hash)
      expect(back).to eq(bundled)
      expect(back.to_s).to eq("BS SP 139 and SP 140:1969+A2:2012")
    end
  end
end
