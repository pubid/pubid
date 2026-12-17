# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Pubid::Nema identifiers (pubid#863)" do
  describe "the observed NEMA designations" do
    it "parses the series form NEMA MG 10070-2026" do
      id = Pubid::Nema.parse("NEMA MG 10070-2026")

      expect(id).to be_a(Pubid::Nema::Identifiers::Standard)
      expect(id.series).to eq("MG")
      expect(id.number).to eq("10070")
      expect(id.year).to eq("2026")
      expect(id.to_s).to eq("NEMA MG 10070-2026")
      expect(id.to_hash).to eq(
        "_type" => "pubid:nema:standard",
        "number" => "10070",
        "series" => "MG",
        "year" => "2026",
      )
    end

    it "parses the store's space form ANSI NEMA MW 01000-2025" do
      id = Pubid::Nema.parse("ANSI NEMA MW 01000-2025")

      expect(id.copublishers.map(&:body)).to eq(["ANSI"])
      expect(id.publisher.to_s).to eq("NEMA")
      expect(id.series).to eq("MW")
      expect(id.number).to eq("01000")
      expect(id.year).to eq("2025")
      # canonical: the slash joint prefix
      expect(id.to_s).to eq("ANSI/NEMA MW 01000-2025")
    end

    it "parses the ANSI/NEMA reaffirmed form" do
      id = Pubid::Nema.parse("ANSI/NEMA C78.377-2017 (R2024)")

      expect(id.copublishers.map(&:body)).to eq(["ANSI"])
      expect(id.series).to eq("C78")
      expect(id.series_separator).to eq(".")
      expect(id.number).to eq("377")
      expect(id.year).to eq("2017")
      expect(id.affirmation_kind).to eq("R")
      expect(id.affirmation_year).to eq("2024")
      expect(id.to_s).to eq("ANSI/NEMA C78.377-2017 (R2024)")
    end

    it "parses the co-publisher chain with the Standard word" do
      id = Pubid::Nema.parse("ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020)")

      expect(id.copublishers.map(&:body)).to eq(["ANSI", "ASHRAE"])
      expect(id.standard_keyword).to eq("Standard")
      expect(id.number).to eq("201")
      expect(id.year).to eq("2016")
      expect(id.affirmation_kind).to eq("RA")
      expect(id.affirmation_year).to eq("2020")
      expect(id.to_s).to eq("ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020)")
    end

    it "parses a bare designation without a series" do
      id = Pubid::Nema.parse("NEMA 250-2014")

      expect(id.series).to be_nil
      expect(id.number).to eq("250")
      expect(id.to_s).to eq("NEMA 250-2014")
    end

    it "leaves the other spaces and marks to the grammar" do
      expect { Pubid::Nema.parse("nonsense") }
        .to raise_error(Pubid::Errors::ParseError)
    end
  end

  describe "the round trip through the hash" do
    [
      "NEMA MG 10070-2026",
      "ANSI/NEMA MW 01000-2025",
      "ANSI/NEMA C78.377-2017 (R2024)",
      "ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020)",
      "NEMA 250-2014",
    ].each do |text|
      it "round-trips #{text}" do
        id = Pubid::Nema.parse(text)
        back = Pubid.from_hash(id.to_hash)

        expect(back).to eq(id)
        expect(back.to_s).to eq(id.to_s)
        expect(back.to_hash).to eq(id.to_hash)
      end
    end
  end

  describe "the official URN" do
    it "renders the series and the year" do
      expect(Pubid::Nema.parse("NEMA MG 10070-2026").to_urn)
        .to eq("urn:nema:10070:2026:series.MG:standard")
    end

    it "renders the affirmation mark and the co-publisher" do
      expect(Pubid::Nema.parse("ANSI/NEMA C78.377-2017 (R2024)").to_urn)
        .to eq("urn:nema:377:2017:series.C78:affirm.R2024:copub.ansi:standard")
    end

    it "renders the chain, the Standard word and the RA mark" do
      expect(Pubid::Nema.parse("ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020)").to_urn)
        .to eq("urn:nema:201:2016:affirm.RA2020:copub.ansi-ashrae:stdword:standard")
    end
  end

  describe "routing" do
    it "routes NEMA-led designations to the NEMA flavor" do
      expect(Pubid.parse("NEMA MG 10070-2026")).to be_a(Pubid::Nema::Identifier)
      expect(Pubid.parse("ANSI NEMA MW 01000-2025")).to be_a(Pubid::Nema::Identifier)
    end

    it "gives the ANSI/NEMA joint prefix to the NEMA flavor" do
      expect(Pubid.parse("ANSI/NEMA C78.377-2017 (R2024)"))
        .to be_a(Pubid::Nema::Identifier)
      expect(Pubid.parse("ANSI/NEMA C78.377-2017 (R2024)").to_s)
        .to eq("ANSI/NEMA C78.377-2017 (R2024)")
    end

    it "keeps the ASHRAE-led chain on the ASHRAE flavor" do
      expect(Pubid.parse("ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020)"))
        .to be_a(Pubid::Ashrae::Identifier)
    end

    it "keeps ANSI able to parse its own ANSI/NEMA form" do
      expect(Pubid::Ansi.parse("ANSI/NEMA C78.377-2017 (R2024)").to_s)
        .to eq("ANSI/NEMA C78.377-2017 (R2024)")
    end
  end

  describe "identity" do
    it "tells the series apart" do
      expect(Pubid::Nema.parse("NEMA MG 10070-2026"))
        .not_to eq(Pubid::Nema.parse("NEMA MW 10070-2026"))
    end

    it "tells the affirmation mark apart" do
      expect(Pubid::Nema.parse("ANSI/NEMA C78.377-2017 (R2024)"))
        .not_to eq(Pubid::Nema.parse("ANSI/NEMA C78.377-2017"))
    end

    it "skips the printed separators" do
      expect(Pubid::Nema.parse("ANSI/NEMA MW 01000-2025"))
        .to eq(Pubid::Nema.parse("ANSI NEMA MW 01000-2025"))
    end

    it "tells the slugs apart" do
      a = Pubid::Nema.parse("NEMA MG 10070-2026").to_slug
      b = Pubid::Nema.parse("NEMA MW 10070-2026").to_slug
      expect(a).not_to eq(b)
      expect(Pubid::Nema.parse("ANSI/NEMA C78.377-2017 (R2024)").to_slug)
        .not_to eq(Pubid::Nema.parse("ANSI/NEMA C78.377-2017").to_slug)
    end
  end

  describe "the pubid-scheme URN" do
    it "round-trips every observed designation" do
      [
        "NEMA MG 10070-2026",
        "ANSI/NEMA MW 01000-2025",
        "ANSI/NEMA C78.377-2017 (R2024)",
        "ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020)",
      ].each do |text|
        id = Pubid::Nema.parse(text)
        urn = id.to_pubid_urn

        expect(urn).to start_with("urn:pubid:nema:")
        expect(Pubid.parse_urn(urn).to_hash).to eq(id.to_hash)
      end
    end
  end
end
