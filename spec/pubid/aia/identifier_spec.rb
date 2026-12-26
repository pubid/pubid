# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Pubid::Aia identifiers (pubid#936)" do
  describe "the observed AIA designations" do
    it "parses the spaced NAS part standard" do
      id = Pubid::Aia.parse("NAS 1149")

      expect(id).to be_a(Pubid::Aia::Identifiers::PartStandard)
      expect(id.series).to eq("NAS")
      expect(id.number).to eq("1149")
      expect(id.to_s).to eq("NAS 1149")
      expect(id.to_hash).to eq(
        "_type" => "pubid:aia:part-standard",
        "number" => "1149",
        "series" => "NAS",
        "series_separator" => " ",
      )
    end

    it "parses the glued mailing spellings" do
      expect(Pubid::Aia.parse("NAS488").to_s).to eq("NAS488")
      expect(Pubid::Aia.parse("NA0132").to_s).to eq("NA0132")
      expect(Pubid::Aia.parse("NA 0132").series).to eq("NA")
      expect(Pubid::Aia.parse("NAM 1113").series).to eq("NAM")
      expect(Pubid::Aia.parse("NASM 24665").series).to eq("NASM")
    end

    it "parses the dash number, style and range faces" do
      dash = Pubid::Aia.parse("NAS9300-003")
      expect(dash.dash_number).to eq("003")
      expect(dash.to_s).to eq("NAS9300-003")

      style = Pubid::Aia.parse("NASM21143/2")
      expect(style.style).to eq("2")
      expect(style.to_s).to eq("NASM21143/2")

      range = Pubid::Aia.parse("NAS1121-NAS1128")
      expect(range.range_end).to eq("NAS1128")
      expect(range.to_s).to eq("NAS1121-NAS1128")
    end

    it "parses the revision faces" do
      spaced = Pubid::Aia.parse("NAS 1149 Rev 3")
      expect(spaced.revision).to eq("3")
      expect(spaced.to_s).to eq("NAS 1149 Rev 3")

      glued = Pubid::Aia.parse("MS 24665RevA")
      expect(glued).to be_a(Pubid::Aia::Identifiers::MilitaryStandard)
      expect(glued.revision).to eq("A")
      expect(glued.revision_marker).to eq("Rev")
      expect(glued.to_s).to eq("MS 24665RevA")
    end

    it "parses the military standard face" do
      id = Pubid::Aia.parse("MS 24665")

      expect(id).to be_a(Pubid::Aia::Identifiers::MilitaryStandard)
      expect(id.series).to eq("MS")
      expect(id.number).to eq("24665")
      expect(id.to_s).to eq("MS 24665")
    end

    it "parses the AIA report face" do
      id = Pubid::Aia.parse("AIA R-017")

      expect(id).to be_a(Pubid::Aia::Identifiers::Report)
      expect(id.report_series).to eq("R")
      expect(id.number).to eq("017")
      expect(id.to_s).to eq("AIA R-017")
      expect(id.to_hash).to eq(
        "_type" => "pubid:aia:report",
        "number" => "017",
        "report_series" => "R",
      )
    end

    it "parses the AIA specification faces" do
      sgc = Pubid::Aia.parse("SGC-1")
      expect(sgc).to be_a(Pubid::Aia::Identifiers::Specification)
      expect(sgc.to_s).to eq("SGC-1")

      numbered = Pubid::Aia.parse("AIA-07500-001")
      expect(numbered.dash_number).to eq("001")
      expect(numbered.to_s).to eq("AIA-07500-001")
    end

    it "parses the joint AIA/NAS face with the copublisher" do
      id = Pubid::Aia.parse("AIA/NAS 979")

      expect(id.copublishers.map(&:body)).to eq(["AIA"])
      expect(id.series).to eq("NAS")
      expect(id.number).to eq("979")
      expect(id.to_s).to eq("AIA/NAS 979")
    end

    it "rejects a bare acronym, the S-Series codes and a bare NA" do
      expect { Pubid::Aia.parse("nonsense") }
        .to raise_error(Pubid::Errors::ParseError)
      expect { Pubid::Aia.parse("NAS") }
        .to raise_error(Pubid::Errors::ParseError)
      expect { Pubid::Aia.parse("S1000D") }
        .to raise_error(Pubid::Errors::ParseError)
      expect { Pubid::Aia.parse("NA to BS EN 1996-1-2:2005") }
        .to raise_error(Pubid::Errors::ParseError)
    end
  end

  describe "the round trip through the hash" do
    [
      "NAS 1149",
      "NAS 1149 Rev 3",
      "NAS9300-003",
      "NAS1121-NAS1128",
      "NASM21143/2",
      "MS 24665RevA",
      "AIA R-017",
      "SGC-1",
      "AIA-07500-001",
      "AIA/NAS 979",
    ].each do |text|
      it "round-trips #{text}" do
        id = Pubid::Aia.parse(text)
        back = Pubid.from_hash(id.to_hash)

        expect(back).to eq(id)
        expect(back.to_s).to eq(id.to_s)
        expect(back.to_hash).to eq(id.to_hash)
      end
    end
  end

  describe "the official URN" do
    it "renders the part standard with its series" do
      expect(Pubid::Aia.parse("NAS 1149").to_urn)
        .to eq("urn:aia:part:1149:series.NAS")
    end

    it "renders the revision and the dash number" do
      expect(Pubid::Aia.parse("NAS 1149 Rev 3").to_urn)
        .to eq("urn:aia:part:1149:series.NAS:rev.3")
      expect(Pubid::Aia.parse("NAS9300-003").to_urn)
        .to eq("urn:aia:part:9300:series.NAS:dash.003")
    end

    it "renders the military standard, report and specification faces" do
      expect(Pubid::Aia.parse("MS 24665RevA").to_urn)
        .to eq("urn:aia:ms:24665:series.MS:rev.A")
      expect(Pubid::Aia.parse("AIA R-017").to_urn)
        .to eq("urn:aia:report:017:rseries.R")
      expect(Pubid::Aia.parse("SGC-1").to_urn)
        .to eq("urn:aia:spec:1:series.SGC")
    end

    it "renders the joint face with its copublisher" do
      expect(Pubid::Aia.parse("AIA/NAS 979").to_urn)
        .to eq("urn:aia:part:979:series.NAS:copub.AIA")
    end
  end

  describe "routing" do
    it "routes the NAS-led designations to the AIA flavor" do
      expect(Pubid.parse("NAS 1149").class)
        .to eq(Pubid::Aia::Identifiers::PartStandard)
      expect(Pubid.parse("MS 24665RevA").class)
        .to eq(Pubid::Aia::Identifiers::MilitaryStandard)
      expect(Pubid.parse("AIA R-017"))
        .to be_a(Pubid::Aia::Identifier)
    end

    it "keeps the S-Series codes on the asd_stan flavor" do
      expect(Pubid.parse("S1000D"))
        .to be_a(Pubid::AsdStan::Identifier)
    end
  end

  describe "identity" do
    it "tells the series apart" do
      expect(Pubid::Aia.parse("NAS 1149"))
        .not_to eq(Pubid::Aia.parse("NASM 1149"))
    end

    it "tells the revision apart" do
      expect(Pubid::Aia.parse("NAS 1149"))
        .not_to eq(Pubid::Aia.parse("NAS 1149 Rev 3"))
    end

    it "skips the printed separators" do
      expect(Pubid::Aia.parse("NA0132")).to eq(Pubid::Aia.parse("NA 0132"))
      expect(Pubid::Aia.parse("NAS 1149 Rev 3"))
        .to eq(Pubid::Aia.parse("NAS 1149 Rev. 3"))
    end

    it "tells the slugs apart" do
      a = Pubid::Aia.parse("NAS 1149").to_slug
      b = Pubid::Aia.parse("NASM 1149").to_slug
      expect(a).not_to eq(b)
    end
  end

  describe "the pubid-scheme URN" do
    it "round-trips every observed designation" do
      [
        "NAS 1149",
        "NAS 1149 Rev 3",
        "NAS9300-003",
        "MS 24665RevA",
        "AIA R-017",
        "SGC-1",
        "AIA/NAS 979",
      ].each do |text|
        id = Pubid::Aia.parse(text)
        urn = id.to_pubid_urn

        expect(urn).to start_with("urn:pubid:aia:")
        expect(Pubid.parse_urn(urn).to_hash).to eq(id.to_hash)
      end
    end
  end
end
