# frozen_string_literal: true

require "spec_helper"

# pubid#912 Tranche B — the owner-decided British series (CP, CSM, QMH, QPL,
# bare OHSAS), the EP edition face, and the residual structural faces the
# withdrawn catalogue prints.
RSpec.describe "Pubid::Bsi Tranche B" do
  def parse(string)
    Pubid::Bsi::Identifier.parse(string)
  end

  {
    "CP 1001:1947" => "CP 1001:1947",
    "CP 1003-1:1964" => "CP 1003-1:1964",
    "CP 123.101:1951" => "CP 123.101:1951",
    "CP 326C:1965" => "CP 326C:1965",
    "CP 341.300-307:1956" => "CP 341.300-307:1956",
    "CP 3 Chapter IV-1:1964" => "CP 3 Chapter IV-1:1964",
    "CP 3:Chapter I(B):1945" => "CP 3:Chapter I(B):1945",
    "CP 3 Chapter IV Part 2:1968" => "CP 3 Chapter IV Part 2:1968",
    "CP3 Chapter IV:1948" => "CP 3 Chapter IV:1948",
    "CSM A:1996" => "CSM A:1996",
    "QMH 100:1995" => "QMH 100:1995",
    "QPL 9002:1999" => "QPL 9002:1999",
    "OHSAS 18001:1999" => "OHSAS 18001:1999",
    "EP 200 Version 3.0" => "EP 200 Version 3.0",
    "17/30342695DC" => "17/30342695DC",
    "DC17/30366495" => "DC17/30366495",
    "BS 1673-5/5.1:1963" => "BS 1673-5/5.1:1963",
    "BS 1673-5/5.2 to 5.4:1964" => "BS 1673-5/5.2 to 5.4:1964",
    "BS 1133 Section 7 Chapter 7.5:1981" => "BS 1133 Section 7 Chapter 7.5:1981",
    "DD 75 Section 2-2.1:1982" => "DD 75 Section 2-2.1:1982",
    "BS 5012 Divisions VI VII and VIII:1927" => "BS 5012 Divisions VI VII and VIII:1927",
    "BS 9300 C083-086 and C494:1971" => "BS 9300 C083-086 and C494:1971",
  }.each do |input, rendered|
    it "parses #{input.inspect} to #{rendered.inspect}" do
      expect(parse(input).to_s).to eq(rendered)
    end

    it "round-trips #{rendered.inspect} through to_hash, from_hash and the pubid URN" do
      id = parse(input)
      expect(Pubid::Bsi::Identifier.from_hash(id.to_hash).to_hash).to eq(id.to_hash)
      expect(Pubid.parse_urn(id.to_pubid_urn).to_hash).to eq(id.to_hash)
    end
  end
end
