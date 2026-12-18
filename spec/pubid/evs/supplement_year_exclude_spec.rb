# frozen_string_literal: true

require "spec_helper"

# pubid#871: an own EVS supplement (`Pubid::Evs::Supplement`) is a value
# object, not an identifier, so the generic `#exclude` recursion never
# reached it and `:supplement_year` left its `year` standing. The TS
# `supplementUndatedNorm` strips the year from every EVS supplement entry;
# Ruby now does the same for every kind (A, AMD, prA, AC, COR, NA, IS).
RSpec.describe "Pubid::Evs::Identifier#exclude — supplement year" do
  def parse(string)
    Pubid::Evs.parse(string)
  end

  describe "an own EVS supplement chain" do
    let(:id) { parse("EVS 807:2016+A1+A2:2022") }

    it "keeps the supplement year on a bare :year exclusion" do
      expect(id.exclude(:year).to_s).to eq("EVS 807+A1+A2:2022")
    end

    it "clears the supplement year on :supplement_year" do
      expect(id.exclude(:supplement_year).to_s).to eq("EVS 807:2016+A1+A2")
    end

    it "clears both years on :year, :supplement_year" do
      expect(id.exclude(:year, :supplement_year).to_s).to eq("EVS 807+A1+A2")
    end

    it "matches the yearless query form after the exclusion" do
      expect(id.exclude(:year, :supplement_year)).to eq(parse("EVS 807+A1+A2"))
    end
  end

  describe "an adoption whose amendment is a cen_cenelec identifier" do
    let(:id) { parse("EVS-EN 13250:2000/A1:2005") }

    it "keeps the existing separation" do
      expect(id.exclude(:year).to_s).to eq("EVS-EN 13250/A1:2005")
      expect(id.exclude(:supplement_year).to_s).to eq("EVS-EN 13250:2000/A1")
      expect(id.exclude(:year, :supplement_year).to_s).to eq("EVS-EN 13250/A1")
    end
  end

  describe "every own supplement kind" do
    kinds = {
      "EVS-ISO 28000:2022+A1:2024" =>
        ["EVS-ISO 28000+A1:2024", "EVS-ISO 28000+A1"],
      "EVS-EN 71-1:2011 AMD1:2014" =>
        ["EVS-EN 71-1 AMD1:2014", "EVS-EN 71-1 AMD1"],
      "EVS-EN 50581:2012+AC:2015" =>
        ["EVS-EN 50581+AC:2015", "EVS-EN 50581+AC"],
      "EVS-EN 50581:2012+COR:2015" =>
        ["EVS-EN 50581+COR:2015", "EVS-EN 50581+COR"],
      "EVS-EN 1993-1-1:2005+NA:2010" =>
        ["EVS-EN 1993-1-1+NA:2010", "EVS-EN 1993-1-1+NA"],
      "EVS-EN 50131-1:2006/IS1:2009" =>
        ["EVS-EN 50131-1/IS1:2009", "EVS-EN 50131-1/IS1"],
    }
    kinds.each do |input, (year_kept, both_cleared)|
      it "clears the year on #{input}" do
        parsed = parse(input)
        expect(parsed.exclude(:year).to_s).to eq(year_kept)
        expect(parsed.exclude(:year, :supplement_year).to_s).to eq(both_cleared)
      end
    end
  end

  describe "a chain with a yearless and a dated supplement" do
    it "clears only the dated entry" do
      id = parse("EVS-EN 1992-1-2:2005+NA+A1:2019")

      expect(id.exclude(:year, :supplement_year).to_s)
        .to eq("EVS-EN 1992-1-2+NA+A1")
    end
  end

  describe "an identifier with no supplements" do
    it "is unaffected" do
      id = parse("EVS 921:2019")

      expect(id.exclude(:year, :supplement_year).to_s).to eq("EVS 921")
    end
  end
end
