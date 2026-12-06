# frozen_string_literal: true

require "spec_helper"

# The three residual EVS designation forms of pubid#826, each read off the
# EVS shop (www.evs.ee) and each closed where the printed form belongs:
#
#   EVS-HD 120 S1:2003                      the HD series (a CENELEC
#                                           harmonization document carries a
#                                           sheet column and a dotted part)
#   EVS/TS 1:2025                           the slash face of the typed plain
#                                           standard
#   EVS-IEC 60050-131:2013+A1+A2+A3:2021    the amendment chains, with the
#                                           national annex among them
RSpec.describe "the residual EVS forms (pubid#826)" do
  describe "the HD series" do
    [
      "EVS-HD 120 S1:2003",
      "EVS-HD 138 S2:2003",
      "EVS-HD 21.11 S1:2001",
      "EVS-HD 21.11 S1:2001/A1:2003",
      "EVS-HD 60364-4-42:2011+A1+A11:2021",
      "EVS-HD 60364-1:2008",
    ].each do |input|
      it "round-trips #{input.inspect}" do
        expect(Pubid::Evs::Identifier.parse(input).to_s).to eq(input)
      end
    end

    it "is a national adoption of a CENELEC harmonization document" do
      identifier = Pubid::Evs::Identifier.parse("EVS-HD 120 S1:2003")

      expect(identifier).to be_a(Pubid::Evs::Identifiers::NationalAdoption)
      expect(identifier.base)
        .to be_a(Pubid::CenCenelec::Identifiers::HarmonizationDocument)
      expect(identifier.base.sheet).to eq("1")
    end

    it "reads the sheet column and the dotted part of the adopted document" do
      base = Pubid::Evs::Identifier.parse("EVS-HD 21.11 S1:2001").base

      expect(base.number).to eq("21")
      expect(base.part).to eq("11")
      expect(base.part_separator).to eq(".")
      expect(base.sheet).to eq("1")
    end

    it "keeps every level of a multi-level dotted part" do
      # HD 384.7.711 S1:2003 is a CEN corpus row that used to be a miss.
      base = Pubid::CenCenelec.parse("HD 384.7.711 S1:2003")

      expect(base.part).to eq("7.711")
      expect(base.to_s).to eq("HD 384.7.711 S1:2003")
    end

    it "answers through the uniform parent accessor" do
      identifier = Pubid::Evs::Identifier.parse("EVS-HD 21.11 S1:2001")

      expect(identifier.root.number).to eq("21")
      expect(identifier.root.part).to eq("11")
      expect(identifier.root.sheet).to eq("1")
    end

    it "carries the sheet into the urn" do
      identifier = Pubid::Evs::Identifier.parse("EVS-HD 120 S1:2003")

      expect(identifier.to_urn).to eq("urn:evs:hd:120:sheet:1:2003")
      expect(identifier.to_pubid_urn)
        .to eq("urn:pubid:evs:cencenelec.hd:120:sheet-1:year-2003:na")
    end

    it "round-trips through the pubid-scheme urn with the dotted part" do
      identifier = Pubid::Evs::Identifier.parse("EVS-HD 21.11 S1:2001")

      expect(Pubid.parse_urn(identifier.to_pubid_urn).to_hash)
        .to eq(identifier.to_hash)
    end

    it "compares the two part spellings as one document" do
      dotted = Pubid::CenCenelec.parse("HD 21.11 S1:2001")
      dashed = Pubid::CenCenelec.parse("HD 21-11 S1:2001")

      expect(dotted).to eq(dashed)
      expect(dotted.to_s).not_to eq(dashed.to_s)
    end

    it "rejects the sheet and the dotted part on every other publisher" do
      expect { Pubid::CenCenelec.parse("EN 100 S1:2000") }
        .to raise_error(Pubid::Errors::ParseError, /cannot carry a sheet/)
      expect { Pubid::CenCenelec.parse("EN 100.5:2000") }
        .to raise_error(Pubid::Errors::ParseError, /cannot carry a dotted part/)
    end
  end

  describe "the slash face of the typed plain standard" do
    it "round-trips" do
      identifier = Pubid::Evs::Identifier.parse("EVS/TS 1:2025")

      expect(identifier.to_s).to eq("EVS/TS 1:2025")
    end

    it "is the plain Estonian standard with the slash separator" do
      identifier = Pubid::Evs::Identifier.parse("EVS/TS 1:2025")

      expect(identifier).to be_a(Pubid::Evs::Identifiers::EstonianStandard)
      expect(identifier.separator).to eq("/")
      expect(identifier.evs_type).to eq("TS")
      expect(identifier.number).to eq("1")
    end

    it "is the same document as the dash spelling" do
      expect(Pubid::Evs::Identifier.parse("EVS/TS 1:2025"))
        .to eq(Pubid::Evs::Identifier.parse("EVS-TS 1:2025"))
    end

    it "rejects the slash before an adoption, which prints its dash" do
      expect { Pubid::Evs::Identifier.parse("EVS/EN 18216:2026") }
        .to raise_error(Pubid::Errors::ParseError, 
                        /belongs to the typed plain standard/)
      expect { Pubid::Evs::Identifier.parse("EVS/ISO 9001:2015") }
        .to raise_error(Pubid::Errors::ParseError, 
                        /belongs to the typed plain standard/)
    end

    it "keys the same urn as the dash spelling" do
      expect(Pubid::Evs::Identifier.parse("EVS/TS 1:2025").to_urn)
        .to eq("urn:evs:ts:1:2025")
    end
  end

  describe "the amendment chains" do
    {
      "EVS 807:2016+A1+A2:2022" => :plain,
      "EVS-IEC 60050-131:2013+A1+A2+A3:2021" => :intl,
      "EVS-EN 71-1:2011+A1+A2+A3:2021" => :adopted,
      "EVS-EN 13480-2:2017+A1+A2+A3+A7:2020/A8:2021" => :adopted,
    }.each do |input, branch|
      it "round-trips #{input.inspect}" do
        expect(Pubid::Evs::Identifier.parse(input).to_s).to eq(input)
      end

      it "keeps every amendment of #{input.inspect}" do
        identifier = Pubid::Evs::Identifier.parse(input)
        expected = case input
                   when /\+A7/ then %w[1 2 3 7 8]
                   when /\+A1\+A2:2022/ then %w[1 2]
                   else %w[1 2 3]
                   end

        expect(amendment_numbers(identifier, branch)).to eq(expected)
      end
    end

    it "reads a chain on a plain Estonian standard as its own list" do
      supplements = Pubid::Evs::Identifier
        .parse("EVS 807:2016+A1+A2:2022").supplements

      expect(supplements.map(&:to_s)).to eq(["+A1", "+A2:2022"])
    end

    it "reads a chain on a direct international adoption as its own list" do
      supplements = Pubid::Evs::Identifier
        .parse("EVS-IEC 60050-131:2013+A1+A2+A3:2021").supplements

      expect(supplements.map(&:to_s)).to eq(["+A1", "+A2", "+A3:2021"])
    end

    it "leaves an EN adoption's own run to the CEN spine" do
      # "+A1+A2+A3" is a consolidated CEN bundle; the EVS list adds nothing.
      identifier = Pubid::Evs::Identifier
        .parse("EVS-EN 71-1:2011+A1+A2+A3:2021")

      expect(identifier.base)
        .to be_a(Pubid::CenCenelec::Identifiers::ConsolidatedIdentifier)
      members = identifier.base.identifiers

      expect(members.first).to be_a(Pubid::CenCenelec::Identifiers::EuropeanNorm)
      expect(members.drop(1).map(&:number)).to eq(%w[1 2 3])
      expect(identifier.supplements).to be_empty
    end

    it "keeps the national annex where the chain prints it" do
      first = Pubid::Evs::Identifier.parse("EVS-EN 1993-1-4:2006+A1+NA+A2:2021")
      second = Pubid::Evs::Identifier.parse("EVS-EN 1992-1-2:2005+NA+A1:2019")

      expect(first.supplements.map(&:to_s)).to eq(["+NA", "+A2:2021"])
      expect(second.supplements.map(&:to_s)).to eq(["+NA", "+A1:2019"])
      expect(first.to_s).to eq("EVS-EN 1993-1-4:2006+A1+NA+A2:2021")
      expect(second.to_s).to eq("EVS-EN 1992-1-2:2005+NA+A1:2019")
    end

    it "reads the mixed run an EN adoption carries whole" do
      # "+A1+A2+A3+A7:2020" is the consolidated bundle, "/A8:2021" the
      # amendment sold beside it. Reading only the first item dropped the
      # rest of the designation.
      identifier = Pubid::Evs::Identifier.parse(
        "EVS-EN 13480-2:2017+A1+A2+A3+A7:2020/A8:2021",
      )
      amendment = identifier.base

      expect(amendment).to be_a(Pubid::CenCenelec::Identifiers::Amendment)
      expect(amendment.number).to eq("8")
      expect(amendment.year).to eq("2021")
      expect(amendment.base)
        .to be_a(Pubid::CenCenelec::Identifiers::ConsolidatedIdentifier)
      expect(identifier.to_s)
        .to eq("EVS-EN 13480-2:2017+A1+A2+A3+A7:2020/A8:2021")
    end

    it "nests a slash chain instead of dropping its tail" do
      identifier = Pubid::CenCenelec.parse("EN 71-1:2011/A1/A2/A3:2021")
      numbers = []
      node = identifier
      while node.is_a?(Pubid::CenCenelec::Identifiers::Amendment)
        numbers << node.number
        node = node.base
      end

      expect(numbers).to eq(%w[3 2 1])
      expect(identifier.to_s).to eq("EN 71-1:2011/A1/A2/A3:2021")
    end

    it "serializes the list and reads it back" do
      identifier = Pubid::Evs::Identifier
        .parse("EVS-EN 1993-1-4:2006+A1+NA+A2:2021")
      hash = identifier.to_hash

      expect(hash["supplements"]).to eq(
        [{ "kind" => "NA", "separator" => "+" },
         { "kind" => "A", "number" => "2", "separator" => "+", 
           "year" => "2021" }],
      )
      expect(Pubid::Evs::Identifier.from_hash(hash)).to eq(identifier)
      expect(Pubid::Evs::Identifier.from_hash(hash).to_s).to eq(identifier.to_s)
    end

    it "rejects a chain that ends on a separator" do
      expect { Pubid::Evs::Identifier.parse("EVS-ISO 28000:2022+A1+") }
        .to raise_error(Pubid::Errors::ParseError)
    end

    it "round-trips every chain through the urn" do
      [
        "EVS 807:2016+A1+A2:2022",
        "EVS-IEC 60050-131:2013+A1+A2+A3:2021",
        "EVS-EN 1992-1-2:2005+NA+A1:2019",
        "EVS-EN 1993-1-4:2006+A1+NA+A2:2021",
        "EVS-EN 13480-2:2017+A1+A2+A3+A7:2020/A8:2021",
      ].each do |input|
        identifier = Pubid::Evs::Identifier.parse(input)

        parsed = Pubid::Evs::UrnParser.new.parse_urn(identifier.to_urn)

        expect(parsed.to_s).to eq(input)
      end
    end

    it "round-trips every chain through the pubid-scheme urn" do
      [
        "EVS 807:2016+A1+A2:2022",
        "EVS-EN 1992-1-2:2005+NA+A1:2019",
        "EVS-EN 13480-2:2017+A1+A2+A3+A7:2020/A8:2021",
      ].each do |input|
        identifier = Pubid::Evs::Identifier.parse(input)

        expect(Pubid.parse_urn(identifier.to_pubid_urn).to_hash)
          .to eq(identifier.to_hash)
      end
    end

    it "skips the separators when it compares and keeps the order" do
      plus = Pubid::Evs::Identifier.parse("EVS-EN 1993-1-4:2006+A1+NA+A2:2021")

      other = Pubid::Evs::Identifier
        .parse("EVS-EN 1993-1-4:2006+A1/NA+A2:2021")

      expect(plus).to eq(other)
      expect(plus).not_to eq(
        Pubid::Evs::Identifier.parse("EVS-EN 1993-1-4:2006+A1+A2:2021+NA"),
      )
    end
  end

  private

  # The amendment ordinals of +identifier+, wherever its branch keeps them:
  # the EVS list for the plain and direct-adoption families, the CEN bundle
  # (and any amendment wrapping it) for an EN adoption's own run.
  def amendment_numbers(identifier, branch)
    unless branch == :adopted
      return identifier.supplements.select(&:amendment?).map(&:number)
    end

    numbers = []
    walk_cen(identifier.base, numbers)
    numbers
  end

  def walk_cen(node, numbers)
    case node
    when Pubid::CenCenelec::Identifiers::ConsolidatedIdentifier
      node.identifiers.each do |member|
        numbers << member.number if member.is_a?(Pubid::CenCenelec::Identifiers::Amendment)
      end
    when Pubid::CenCenelec::Identifiers::Amendment
      walk_cen(node.base, numbers) if node.base
      numbers << node.number
    end
  end
end
