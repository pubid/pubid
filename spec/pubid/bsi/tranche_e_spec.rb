# frozen_string_literal: true

require "spec_helper"

# pubid#912 Tranche E — the 78 catalogue product-form rows of the issue
# §4.1 classification (parenthesised product/format qualifiers, trailing
# SET tails, product-form/marketing words), under the owner-approved
# "SPECIAL CASE" of pubid-grammar#226: exact curated ids in
# `CATALOGUE_EXCEPTIONS` so the raw printed catalogue string parses to
# its base designation.
RSpec.describe "Pubid::Bsi Tranche E catalogue product forms" do
  def parse(string)
    Pubid::Bsi::Identifier.parse(string)
  end

  # parenthesised product/format qualifier (42)
  {
    "BS 1339-2:2009 (CD-ROM)" => "BS 1339-2:2009",
    "BS 25999-1:2006 (Spanish) (Paperback)" => "BS 25999-1:2006 (Spanish)",
    "BS 25999-1:2006 (USA Edition)" => "BS 25999-1:2006",
    "BS 25999-2:2007 (Spanish) (Paperback)" => "BS 25999-2:2007 (Spanish)",
    "BS 25999-2:2007 (USA Edition)" => "BS 25999-2:2007",
    "BS 5261C:2005 (Pack of 10)" => "BS 5261C:2005",
    "BS 5261C:2005 (Pack of 100 laminated)" => "BS 5261C:2005",
    "BS 5261C:2005 (Pack of 20)" => "BS 5261C:2005",
    "BS 5261C:2005 (Pack of 50)" => "BS 5261C:2005",
    "BS 5983-6:1983 (AS ISO 6811:1983)" => "BS 5983-6:1983",
    "BS 6068-5.24:1999 (AS ISO 14669:1999)" => "BS 6068-5.24:1999",
    "BS 7000-6:2005 (large print version)" => "BS 7000-6:2005",
    "BS 7255:2001 (UPDATED POCKET BOOK A6)" => "BS 7255:2001",
    "BS 7255:2001 (pocket book a6)" => "BS 7255:2001",
    "BS 7799 User Desktop Version (A5 PK5)" => "BS 7799",
    "BS 8541-2:2011 (CD-ROM)" => "BS 8541-2:2011",
    "BS EN 50341 Parts 1-3:2001 (CD-ROM)" => "BS EN 50341-1-3:2001",
    "BS EN 50361:2001 (CAD files)" => "BS EN 50361:2001",
    "BS EN 60118-6:1999 (Edition 2)" => "BS EN 60118-6:1999",
    "BS EN 61158-6:2004 (CD-ROM)" => "BS EN 61158-6:2004",
    "BS EN 61850-7-3:2011+A1:2020 (CD-ROM)" => "BS EN 61850-7-3:2011+A1:2020",
    "BS EN 61850-7-4:2010+A1:2020 (CD-ROM)" => "BS EN 61850-7-4:2010+A1:2020",
    "BS EN ISO 13628-4:2010 (CD-ROM)" => "BS EN ISO 13628-4:2010",
    "BS EN ISO 15223-1:2016 (CD-ROM)" => "BS EN ISO 15223-1:2016",
    "BS EN ISO 15223-1:2021+A1:2025 (CD-ROM+PDF)" => "BS EN ISO 15223-1:2021+A1:2025",
    "BS EN ISO 19011:2002 (A5 Laminated)" => "BS EN ISO 19011:2002",
    "BS EN ISO 19011:2002 (A5 VERSION)" => "BS EN ISO 19011:2002",
    "BS EN ISO 4413:2010 (CD-ROM)" => "BS EN ISO 4413:2010",
    "BS EN ISO 5943:2006 (EDTN 1)" => "BS EN ISO 5943:2006",
    "BS EN ISO 9001:2000 (A5 Laminated)" => "BS EN ISO 9001:2000",
    "BS EN ISO 9001:2008 (A5 Laminated)" => "BS EN ISO 9001:2008",
    "BS IEC 61691-1-1:2004 (CD-ROM)" => "BS IEC 61691-1-1:2004",
    "BS IEC 61691-4:2004 (CD ROM)" => "BS IEC 61691-4:2004",
    "BS IEC 61691-5:2004 (CD ROM)" => "BS IEC 61691-5:2004",
    "BS ISO 12640-3:2007 (CD-ROM)" => "BS ISO 12640-3:2007",
    "BS ISO 12640-5:2013 (CD-ROM)" => "BS ISO 12640-5:2013",
    "BS ISO 6811:1998 (AS BS 5983-6:1983)" => "BS ISO 6811:1998",
    "BS ISO/IEC 15948:2004 (CD-ROM)" => "BS ISO/IEC 15948:2004",
    "BS ISO/IEC 1989:2014 (CD-ROM)" => "BS ISO/IEC 1989:2014",
    "BS ISO/IEC 9075-9:2001 (CD-ROM)" => "BS ISO/IEC 9075-9:2001",
    "BS ISO/IEC 9945 (Pts 1-4):2003 (CD-ROM)" => "BS ISO/IEC 9945-1-4:2003",
    "PAS 79:2007 (Hard Copy)" => "PAS 79:2007",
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

  # trailing SET / - SET (set product) (13)
  {
    "BS 1006:B01C:LFS4:1990 - SET" => "BS 1006:B01C:LFS4:1990",
    "BS 2059/1:1957 - SET" => "BS 2059/1:1957",
    "BS 2059/2:1957 - SET" => "BS 2059/2:1957",
    "BS 2059/3:1957 - SET" => "BS 2059/3:1957",
    "BS 3999-5:1990 - SET" => "BS 3999-5:1990",
    "BS 7671:2018+A4:2026 - SET" => "BS 7671:2018+A4:2026",
    "BS 8895 Series - SET" => "BS 8895",
    "BS EN 60384-20:1999 - SET" => "BS EN 60384-20:1999",
    "BS EN 60512-11-8:1999 - SET" => "BS EN 60512-11-8:1999",
    "BS EN 61196-3:1999 - SET" => "BS EN 61196-3:1999",
    "BS EN ISO 15755:2000 - SET" => "BS EN ISO 15755:2000",
    "BS ISO 15360-1:2000 - SET" => "BS ISO 15360-1:2000",
    "BS ISO/IEC 17799 GERMAN - SET" => "BS ISO/IEC 17799",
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

  # trailing product-form / marketing words (23) plus the three rows the
  # testsuite negative ledger pinned until the graduation round
  {
    "BS 308 Students Edition" => "BS 308",
    "BS 5499 CD-ROM" => "BS 5499",
    "BS 8800 HEALTH SAFETY ELECTRONIC BOOK" => "BS 8800",
    "BS 8888:2002 CD-ROM" => "BS 8888:2002",
    "BS 8888:2013 CDROM" => "BS 8888:2013",
    "BS 8888:2017 CDROM" => "BS 8888:2017",
    "BS EN 1794-2:2003 Version 1" => "BS EN 1794-2:2003",
    "BS EN 20105-A02:1994 Grey Colour Scales" => "BS EN 20105-A02:1994",
    "BS EN 20105-A03:1994 Colour Scale" => "BS EN 20105-A03:1994",
    "BS EN ISO 15223-1:2021+A1:2025 CD-ROM" => "BS EN ISO 15223-1:2021+A1:2025",
    "BS ISO 55000 Series Kit" => "BS ISO 55000",
    "BS ISO 55000:2014 Combined IAM" => "BS ISO 55000:2014",
    "BS ISO/IEC 14478-2:1998 Version 2" => "BS ISO/IEC 14478-2:1998",
    "BS ISO/IEC 14651:2001 CD-ROM" => "BS ISO/IEC 14651:2001",
    "PAS 233:2021 Congolese French" => "PAS 233:2021",
    "PAS 234:2021 Congolese French" => "PAS 234:2021",
    "PAS 235:2022 Congolese French" => "PAS 235:2022",
    "PAS 78:2005 Audio format" => "PAS 78:2005",
    "PAS 78:2005 Easyread Format" => "PAS 78:2005",
    "PAS 78:2005 Large Print" => "PAS 78:2005",
    "PAS 78:2006 WELSH TRANSLATION" => "PAS 78:2006",
    "PAS 9980:2022 - Digital" => "PAS 9980:2022",
    "PAS 9980:2022 - Hardcopy" => "PAS 9980:2022",
    "BS 5499-11:2002 (AMD 16783)" => "BS 5499-11:2002",
    "PD ISO 22000:2018 Handbook" => "PD ISO 22000:2018",
    "PD ISO 45001:2018 Handbook" => "PD ISO 45001:2018",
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

  it "leaves a non-designation catalogue product unparseable" do
    expect { parse("BSI Shade gauge") }.to raise_error(Pubid::Errors::ParseError)
  end
end
