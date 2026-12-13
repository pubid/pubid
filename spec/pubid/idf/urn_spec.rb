# frozen_string_literal: true

require "rspec"
require_relative "../../../lib/pubid/idf"

RSpec.describe "IDF URN Generation" do
  describe "#to_urn" do
    # Skip - IDF doesn't have to_urn method implemented yet
    it "generates URN for basic identifier" do
      id = Pubid::Idf.parse("IDF 87:2019")
      urn = id.to_urn
      expect(urn).to start_with("urn:idf:")
    end
  end

  describe "URN format compliance" do
    # Skip - IDF doesn't have to_urn method implemented yet
    it "follows URN format" do
      id = Pubid::Idf.parse("IDF 87:2019")
      urn = id.to_urn
      expect(urn).to start_with("urn:")
    end
  end

  describe "the supplement URN carries its base (pubid#827)" do
    it "is the base's URN plus the supplement layer" do
      urn_of = ->(text) { Pubid::Idf.parse(text).to_urn }

      expect(urn_of.call("IDF 146:2003/AMD 1:2023"))
        .to eq("urn:idf:146:2003:amd:1:2023")
      expect(urn_of.call("IDF 148-1:2008/COR 1:2009"))
        .to eq("urn:idf:148:-1:2008:cor:1:2009")
      expect(urn_of.call("IDF/RM 254:2022/AMD 1:2023"))
        .to eq("urn:idf:254:2022:rm:amd:1:2023")
    end

    it "keeps supplements of different documents apart" do
      first_amendment = Pubid::Idf.parse("IDF 146:2003/AMD 1:2023")
      second_amendment = Pubid::Idf.parse("IDF 150:1990/AMD 1:2023")

      expect(first_amendment.to_urn).not_to eq(second_amendment.to_urn)
    end

    it "carries the supplement's own stage iteration and languages" do
      iterated = Pubid::Idf.parse("IDF 146:2003/AMD 1.2:2023")
      languaged = Pubid::Idf.parse("IDF 146:2003/AMD 1:2023(en)")

      expect(iterated.to_urn).to eq("urn:idf:146:2003:amd:1:iter-2:2023")
      expect(languaged.to_urn).to eq("urn:idf:146:2003:amd:1:2023:en")
    end
  end

  describe "the base URN carries every face" do
    it "names the typed stage without spaces" do
      reviewed_method = Pubid::Idf.parse("IDF/RM 254:2022")
      approved_work_item = Pubid::Idf.parse("IDF/AWI RM 123:2020")

      expect(reviewed_method.to_urn).to eq("urn:idf:254:2022:rm")
      expect(approved_work_item.to_urn).to eq("urn:idf:123:2020:awirm")
    end

    it "names the stage iteration and the languages" do
      iterated = Pubid::Idf.parse("IDF 123.2:2010")
      languaged = Pubid::Idf.parse("IDF 146:2003(en,fr)")

      expect(iterated.to_urn).to eq("urn:idf:123:2010:iter-2:")
      expect(languaged.to_urn).to eq("urn:idf:146:2003::en,fr")
    end
  end
end
