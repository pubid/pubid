# frozen_string_literal: true

require "spec_helper"

RSpec.describe "lane keys" do
  Pubid.eager_load_flavors!

  def undated(id)
    id.exclude(:year).to_s
  end

  def all_parts(id)
    id.to_all_parts.to_s
  end

  describe "an implicit IEC adoption keeps the year" do
    {
      Pubid::CenCenelec => ["EN 60052:2003", "EN 60052:2003",
                            "EN 60052"],
      Pubid::CenPfs => ["EN 60052:2003", "EN 60052:2003", "EN 60052"],
      Pubid::Evs => ["EVS-EN 60052:2003", "EVS-EN 60052:2003",
                     "EVS-EN 60052"],
      Pubid::Bsi => ["BS EN 60477:1999", "BS EN 60477:1999",
                     "BS EN 60477"],
    }.each do |flavor, (input, dated, undated_key)|
      it "#{flavor.name}: #{input}" do
        id = flavor.parse(input)
        expect(id.to_s).to eq(dated)
        expect(undated(id)).to eq(undated_key)
        expect(flavor.parse(id.to_s)).to eq(id)
      end
    end

    it "puts the year on the adopted IEC record, as the explicit form does" do
      implicit = Pubid::CenCenelec.parse("EN 60052:2003")
      explicit = Pubid::CenCenelec.parse("EN IEC 60052:2003")
      expect(implicit.exclude(:implicit_adoption).to_hash)
        .to eq(explicit.to_hash)
      expect(implicit).to eq(explicit)
    end

    it "keeps the base year of a BSI consolidated implicit adoption" do
      id = Pubid::Bsi.parse("BS EN 60065:2014+A11:2017")
      expect(id.to_s).to eq("BS EN 60065:2014+A11:2017")
    end

    it "gives two editions two dated keys" do
      first = Pubid::Evs.parse("EVS-EN 60052:2003")
      second = Pubid::Evs.parse("EVS-EN 60052:2010")
      expect(first.to_s).not_to eq(second.to_s)
    end
  end

  describe "an IEEE joint development" do
    it "renders the edition in the input spelling" do
      id = Pubid::Ieee.parse("IEC/IEEE P63195.2/E-2-2020-02")
      expect(id.to_s).to eq("IEC/IEEE P63195.2/E-2-2020-02")
      expect(Pubid::Ieee.parse(id.to_s)).to eq(id)
    end

    it "gives two editions two dated keys" do
      second = Pubid::Ieee.parse("IEC/IEEE P63195.2/E-2-2020-02")
      third = Pubid::Ieee.parse("IEC/IEEE P63195.2/E-3-2020-02")
      expect(second.to_s).not_to eq(third.to_s)
    end

    it "drops the edition month with the year" do
      id = Pubid::Ieee.parse("IEC/IEEE P63195.2/E-2-2020-02")
      expect(undated(id)).to eq("IEC/IEEE P63195.2/E-2")
      expect(all_parts(id)).to eq("IEC/IEEE P63195 (all parts)")
    end

    it "renders a plain IEEE draft next to an ISO stage" do
      id = Pubid::Ieee.parse("IEC/IEEE P63198.2775/D-6.1_CDV_March-2022")
      expect(id.to_s).to eq("IEC/IEEE CDV P63198.2775/D6.1, March 2022")
      expect(Pubid::Ieee.parse(id.to_s)).to eq(id)
    end

    it "keeps a text month, which the edition spelling cannot carry" do
      id = Pubid::Ieee.parse("IEC/IEEE P63195.2/E-2, February 2020")
      expect(id.to_s).to eq("IEC/IEEE P63195.2, February 2020")
    end

    it "keeps a parseable face for an edition that is not whole" do
      id = Pubid::Ieee.parse("ISO/IEC/IEEE FDIS P15289 Edition 2.1 2016")
      expect { Pubid::Ieee.parse(id.to_s) }.not_to raise_error
    end
  end

  describe "a removed value leaves no stray token" do
    {
      [Pubid::Bsi, "14/30300822 DC"] => [:undated, "30300822 DC"],
      [Pubid::Bipm, "CIPM DECN 101-1 (2012)"] =>
        [:all_parts, "CIPM DECN 101-1 (all parts)"],
      [Pubid::Bipm, "BIPM CCEM-GD-RSI-1 Appendix 2 Part 4.2"] =>
        [:all_parts, "CCEM-GD-RSI-1 (all parts)"],
      [Pubid::Eu, "EU Regulation 1227/2011"] =>
        [:undated, "EU Regulation 1227/2011"],
      [Pubid::Cie, "CIE S 011/E:2003 (ISO 15469:2004(E))"] =>
        [:undated, "CIE S 011/E (ISO 15469:2004(E))"],
      [Pubid::Oiml, "Amendment (2004) to OIML D 2 (E)"] =>
        [:undated, "Amendment to OIML D 2 (E)"],
      [Pubid::Oiml, "OIML-CS OD-01 Edition 4"] =>
        [:all_parts, "OIML-CS OD-01 (all parts)"],
      [Pubid::Ieee, "IEC/IEEE 60214-2:2019"] =>
        [:all_parts, "IEC/IEEE 60214 (all parts)"],
      [Pubid::Ieee, "IEC/IEEE 60076-57-129:2017"] =>
        [:all_parts, "IEC/IEEE 60076 (all parts)"],
    }.each do |(flavor, input), (key, expected)|
      it "#{flavor.name}: #{input} -> #{key}" do
        expect(public_send(key, flavor.parse(input))).to eq(expected)
      end
    end
  end

  describe "the open render gaps of relaton-api-js#188" do
    {
      [Pubid::Bsi, "BS 1902-2.3:Addendum No. 1:1976"] => [
        "BS 1902-2.3:Addendum No. 1:1976",
        "BS 1902-2.3:Addendum No. 1:1976",
        "BS 1902:Addendum No. 1:1976 (all parts)",
      ],
      [Pubid::Ieee, "IEEE Std 844.1-2017/CSA C22.2 No. 293.1-17"] => [
        "IEEE Std 844.1-2017/CSA C22.2 NO. 293.1-17",
        "IEEE Std 844.1/CSA C22.2 NO. 293.1",
        "IEEE Std 844/CSA C22.2 NO. 293.1 (all parts)",
      ],
      [Pubid::Csa,
       "CAN/CSA-C22.2 NO. 60601-1:14 + A2:22 (R2022) (CONSOLIDATED)"] => [
         "CAN/CSA-C22.2-60601-1:14 + A2:22 (R2022)",
         "CAN/CSA-C22.2-60601-1 + A2:22",
         "CAN/CSA-C22.2-60601-1 + A2:22 (all parts)",
       ],
    }.each do |(flavor, input), (dated, undated_key, all_parts_key)|
      it "#{flavor.name}: #{input}" do
        id = flavor.parse(input)
        expect(id.to_s).to eq(dated)
        expect(undated(id)).to eq(undated_key)
        expect(all_parts(id)).to eq(all_parts_key)
      end
    end

    it "renders no BSI addendum with a double space" do
      path = File.expand_path(
        "../fixtures/bsi/identifiers/full/addendum.txt", __dir__
      )
      inputs = File.readlines(path, chomp: true).grep_v(/\A#|\A\z/)
      expect(inputs).not_to be_empty
      renders = inputs.map { |input| Pubid::Bsi.parse(input).to_s }
      expect(renders.grep(/  /)).to be_empty
    end

    it "keeps the CSA half of an IEEE/CSA id under exclude(:date)" do
      id = Pubid::Ieee.parse("IEEE Std 844.1-2017/CSA C22.2 No. 293.1-17")
      expect(id.exclude(:date).to_s)
        .to eq("IEEE Std 844.1/CSA C22.2 NO. 293.1")
    end

    it "does not change the receiver of an IEEE/CSA exclude" do
      id = Pubid::Ieee.parse("IEEE Std 844.1-2017/CSA C22.2 No. 293.1-17")
      id.exclude(:year)
      expect(id.to_s).to eq("IEEE Std 844.1-2017/CSA C22.2 NO. 293.1-17")
    end

    it "clears the bundled amendment year only on :supplement_year" do
      id = Pubid::Csa.parse("CAN/CSA-C22.2 NO. 60601-1:14 + A2:22 (R2022)")
      expect(id.exclude(:date).to_s)
        .to eq("CAN/CSA-C22.2-60601-1 + A2:22 (R2022)")
      expect(id.exclude(:year, :supplement_year).to_s)
        .to eq("CAN/CSA-C22.2-60601-1 + A2")
      expect(id.exclude(:supplement_year).to_s)
        .to eq("CAN/CSA-C22.2-60601-1:14 + A2 (R2022)")
    end

    it "drops the CSA bundle to its base under a structural key" do
      id = Pubid::Csa.parse("CAN/CSA-C22.2 NO. 60601-1:14 + A2:22 (R2022)")
      expect(id.exclude(:amendment, :year).to_s)
        .to eq("CAN/CSA-C22.2-60601-1")
    end
  end

  describe "the undated key parses back" do
    {
      [Pubid::Bsi, "14/30300822 DC"] => "30300822 DC",
      [Pubid::Cie, "CIE S 011/E:2003 (ISO 15469:2004(E))"] =>
        "CIE S 011/E (ISO 15469:2004(E))",
      [Pubid::Oiml, "Amendment (2004) to OIML D 2 (E)"] =>
        "Amendment to OIML D 2 (E)",
      [Pubid::Ieee, "IEEE Std 844.1-2017/CSA C22.2 No. 293.1-17"] =>
        "IEEE Std 844.1/CSA C22.2 NO. 293.1",
      [Pubid::Csa,
       "CAN/CSA-C22.2 NO. 60601-1:14 + A2:22 (R2022) (CONSOLIDATED)"] =>
        "CAN/CSA-C22.2-60601-1 + A2:22",
    }.each do |(flavor, input), undated_key|
      it "#{flavor.name}: #{undated_key}" do
        key = flavor.parse(input).exclude(:year)
        expect(key.to_s).to eq(undated_key)
        expect(flavor.parse(undated_key)).to eq(key)
      end
    end

    it "parses the IEEE/CSA all-parts key" do
      id = Pubid::Ieee.parse("IEEE Std 844.1-2017/CSA C22.2 No. 293.1-17")
      key = all_parts(id)
      expect(Pubid::Ieee.parse(key).to_s).to eq(key)
    end

    it "gives the NO. and the dash spelling of a CSA bundle one identifier" do
      spelled = Pubid::Csa.parse("CAN/CSA-C22.2 NO. 60601-1:14 + A2:22 (R2022)")
      dashed = Pubid::Csa.parse("CAN/CSA-C22.2-60601-1:14 + A2:22 (R2022)")
      expect(spelled.base).to be_a(Pubid::Csa::Identifiers::Standard)
      expect(spelled.to_hash).to eq(dashed.to_hash)
      expect(Pubid::Csa.parse(spelled.to_s)).to eq(spelled)
    end

    ["CSA C22.2-60601-1:F14 + A2:22", "CSA C22.2 NO. 60601-1:F14 + A2:22",
     "CSA C22.2 NO. 60601-1:M89 + A2:22"].each do |input|
      it "keeps the year prefix of a CEC bundle base: #{input}" do
        id = Pubid::Csa.parse(input)
        expect(id.to_s).to eq(input.sub(" NO. ", "-"))
        expect(Pubid::Csa.parse(id.to_s)).to eq(id)
      end
    end

    it "keeps the year prefix of a deserialized CEC bundle base" do
      id = Pubid::Csa::Identifiers::Bundled.new(
        base: Pubid::Csa::Identifiers::Cec.new(
          cec_part: Pubid::Components::Code.new(value: "C22.2"),
          no_number: Pubid::Components::Code.new(value: "60601-1"),
          year: "2014", year_format: "colon", year_prefix: "F",
        ),
        bundled_with: [Pubid::Csa.parse("CSA A2:22")],
      )
      expect(id.to_s).to start_with("CSA C22.2-60601-1:F14 + ")
    end

    it "keeps the language in the undated key of a CIE supplement" do
      id = Pubid::Cie.parse("CIE DIS 025-SP1/E:2019")
      expect(undated(id)).to eq("CIE DIS 025-SP1/E")
    end
  end

  describe "the undated key drops the reaffirmation year" do
    {
      Pubid::Asme => ["ASME B1.1-2003 (R2008)", "ASME B1.1"],
      Pubid::Ieee => ["IEEE Std 802.3-2008 (R2010)", "IEEE Std 802.3"],
      Pubid::Csa => ["CSA C22.2 NO. 1-04 (R2009)", "CSA C22.2 NO. 1"],
      Pubid::Amca => ["AMCA Standard 803-02 (R2008)", "AMCA Standard 803"],
      Pubid::Ashrae => ["ASHRAE Guideline 20-2010 (RA2016)",
                        "ASHRAE Guideline 20"],
    }.each do |flavor, (input, undated_key)|
      it "#{flavor.name}: #{input}" do
        id = flavor.parse(input)
        expect(id.to_s).to eq(input)
        expect(undated(id)).to eq(undated_key)
      end
    end

    it "drops a list of reaffirmation years" do
      id = Pubid::Ieee.parse("IEEE Std 802.3-2008 (R2010, R2015)")
      expect(undated(id)).to eq("IEEE Std 802.3")
    end

    it "keeps the reaffirmation year under exclude(:date)" do
      id = Pubid::Ieee.parse("IEEE Std 802.3-2008 (R2010)")
      expect(id.exclude(:date).to_s).to eq("IEEE Std 802.3 (R2010)")
    end
  end
end
