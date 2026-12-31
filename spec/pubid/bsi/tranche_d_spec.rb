# frozen_string_literal: true

require "spec_helper"

# pubid#912 Tranche D — the remaining BSI catalogue rows of relaton-data-bsi#2
# under the owner-approved policy of pubid-grammar#226: the spate normalising
# folds (combined part ranges, method lists, elided lists, the IWA set
# member, the v-suffixed and media-qualified rows) and the curated enumerated
# exceptions (product/form qualifiers, typos, the ASIS/BSI twin).
RSpec.describe "Pubid::Bsi Tranche D catalogue forms" do
  def parse(string)
    Pubid::Bsi::Identifier.parse(string)
  end

  {
    "BS ISO/IEC TR14496-9:2004 (CD-ROM)" => "BS ISO/IEC TR 14496-9:2004",
    "BS EN 17549-2:2023 (CD-ROM)" => "BS EN 17549-2:2023",
    "BS EN 61000-3-3:2013+A2:2021 SET" => "BS EN 61000-3-3:2013+A2:2021",
    "BS ISO 26000:2010 + IWA 26:2017" => "BS ISO 26000:2010 + BS IWA 26:2017",
    "BS ISO/IEC 14478-2:1998 v2" => "BS ISO/IEC 14478-2:1998",
    "BS ISO/IEC 9945 (Pts 1-4):2003" => "BS ISO/IEC 9945-1-4:2003",
    "BS ISO/IEC 27001:2005/BS 7799-2:2005" => "BS ISO/IEC 27001:2005",
    "BS EN ISO 19650-2:2018 & Revised NA" => "BS EN ISO 19650-2:2018",
    "BS EN 50341 Parts 1-3:2001" => "BS EN 50341-1-3:2001",
    "PAS 78:2005 CD ROM Format" => "PAS 78:2005",
    "BS EN 1053:1996 (BS 2782-11:METHOD 1112B:1996)" => "BS EN 1053:1996",
    "BS EN ISO 8501-1:Supplement:2001" => "BS EN ISO 8501-1:2001",
    "BS EN 1794-2:2003 v1" => "BS EN 1794-2:2003",
    "BS A 266; A 267 [...]:1977" => "BS A 266; A 267:1977",
    "BS A 287; A 288 [...]:1982" => "BS A 287; A 288:1982",
    "BS A 281; A 282 [...]:1981" => "BS A 281; A 282:1981",
    "BS A 260; A 261 [...]:1976" => "BS A 260; A 261:1976",
    "BS A 254; A 255 [...]:1976" => "BS A 254; A 255:1976",
    "BS 2A 204; 2A 206 [...]:1963" => "BS 2A 204; 2A 206:1963",
    "BS 573; 574 [...]:1973" => "BS 573; 574:1973",
    "BS 2782-1:Methods 120A; 120B [...]:1990" => "BS 2782-1:Methods 120A and 120B:1990",
    "ITS MF- BS 15000:2000" => "BS 15000:2000",
    "BS AU 140/1 1967 BS AU 48 1965" => "BS AU 140-1:1967",
    "SET of 188 - BS EN 1991-1-2:2002 & NA" => "BS EN 1991-1-2:2002",
    "ASIS/BSI BCM.01:2010" => "BS BCM.01:2010",
    "Advanced Access ISO/IEC 20000-1" => "ISO/IEC 20000-1",
    "PAS 2030:2012 Edition 2" => "PAS 2030:2012 v2",
  }.each do |input, rendered|
    it "parses #{input.inspect} to #{rendered.inspect}" do
      expect(parse(input).to_s).to eq(rendered)
    end

    it "round-trips #{input.inspect} through to_hash and from_hash" do
      id = parse(input)
      expect(Pubid::Bsi::Identifier.from_hash(id.to_hash).to_hash).to eq(id.to_hash)
    end

    it "re-parses the canonical #{rendered.inspect} to the same hash" do
      expect(parse(rendered).to_hash).to eq(parse(input).to_hash)
    end
  end
end
