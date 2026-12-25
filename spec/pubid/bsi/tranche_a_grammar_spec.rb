# frozen_string_literal: true

# The grammar-level half of pubid#912 Tranche A — the BSI catalogue's
# printed faces that the baked grammar now reads. One row per admitted
# construct: parse → class → rendered form, and a shared round-trip block
# (to_urn, to_hash, from_hash(to_hash).to_hash).
RSpec.describe "Pubid::Bsi grammar tranche A (pubid#912)" do
  # [input, identifier class (short), rendered form]
  # A rendered form different from the input is a normalising parse — the
  # catalogue's printed word face folding onto the canonical one, exactly
  # as ":Part 1" already folds to "-1".
  TABLE = [
    # 1. word-form range / list part expressions (BundledIdentifier)
    ["BS 1748:Parts 1-5:1961", "BundledIdentifier", "BS 1748:Parts 1-5:1961"],
    ["BS 1133:Sections 1 to 3:1989", "BundledIdentifier", "BS 1133:Sections 1 to 3:1989"],
    ["BS 3521:Parts 1 & 2:1962", "BundledIdentifier", "BS 3521:Parts 1 & 2:1962"],
    ["BS 903:Parts B1 to B5:1958", "BundledIdentifier", "BS 903:Parts B1 to B5:1958"],
    ["BS 903:Parts B11 & B12:1960", "BundledIdentifier", "BS 903:Parts B11 & B12:1960"],
    ["BS 9925:Part 02.01 and Part 02.02:1988", "BundledIdentifier", "BS 9925:Part 02.01 and 02.02:1988"],
    ["BS CECC 40301 001 to 004:1977", "BundledIdentifier", "BS CECC 40301 001 to 004:1977"],
    # 2. post-number code words (SupplementDocument with a `supplement_word`)
    ["BS 2782 Introduction:1975", "SupplementDocument", "BS 2782 Introduction:1975"],
    ["BS 3900:Introduction:1969", "SupplementDocument", "BS 3900:Introduction:1969"],
    ["BS 3900 Introduction:1969", "SupplementDocument", "BS 3900 Introduction:1969"],
    ["BS 1000:Auxiliaries:1974", "SupplementDocument", "BS 1000:Auxiliaries:1974"],
    ["BS 5012 Division XVII:1923", "SupplementDocument", "BS 5012 Division XVII:1923"],
    ["BS 4657:Test Chart 2", "SupplementDocument", "BS 4657:Test Chart 2"],
    ["BS 3939:Guiding principles:1970", "SupplementDocument", "BS 3939:Guiding principles:1970"],
    ["BS 4618 Introduction:1970", "SupplementDocument", "BS 4618 Introduction:1970"],
    ["BS 5350:General Introduction:1976", "SupplementDocument", "BS 5350:General Introduction:1976"],
    ["BS 1000 Auxiliaries I(e)-1:1980", "SupplementDocument", "BS 1000 Auxiliaries I(e)-1:1980"],
    ["BS 1000:Aux 1e [71+73]:2001", "SupplementDocument", "BS 1000:Aux 1e [71+73]:2001"],
    ["BS 1000:Auxiliaries 1e [41/435]:1999", "SupplementDocument", "BS 1000:Auxiliaries 1e [41/435]:1999"],
    ["BS AU 143c:Extract:1984", "SupplementDocument", "BS AU 143c:Extract:1984"],
    ["BS 1133 SUP1:1943", "SupplementDocument", "BS 1133 Supplement 1:1943"],
    ["BS 499-1:Supplement:1992", "SupplementDocument", "BS 499-1:Supplement:1992"],
    # 3. slash-letter test-method / supplement code
    ["BS 1374/K:1972", "BritishStandard", "BS 1374/K:1972"],
    ["BS 2011-2.1Z/AD:1977", "BritishStandard", "BS 2011-2.1Z/AD:1977"],
    ["BS 2011-2.1Z/ABDM:1983", "BritishStandard", "BS 2011-2.1Z/ABDM:1983"],
    ["BS 2011-2.2Z/AFc:1984", "BritishStandard", "BS 2011-2.2Z/AFc:1984"],
    ["BS 2011-3Z/AM & Z/BM:1977", "BritishStandard", "BS 2011-3Z/AM & Z/BM:1977"],
    ["BS 2011:Part 2.1Z/ABDM:1968", "BritishStandard", "BS 2011-2.1Z/ABDM:1968"],
    ["BS 1133/9C:1967", "BritishStandard", "BS 1133/9C:1967"],
    ["BS 5736/2PRS:1986", "BritishStandard", "BS 5736/2PRS:1986"],
    # 4. BS AU sub-part forms
    ["BS AU 50-1-0c:1977", "AerospaceStandard", "BS AU 50-1-0c:1977"],
    ["BS AU 50-1-2G:1990", "AerospaceStandard", "BS AU 50-1-2G:1990"],
    ["BS AU 159 CV:1974", "AerospaceStandard", "BS AU 159 CV:1974"],
    ["BS AU 159 PV:1974", "AerospaceStandard", "BS AU 159 PV:1974"],
    # 5. BSI Flex version / date forms
    ["BSI Flex 1903 v2.0 2024-06", "Flex", "BSI Flex 1903 v2.0:2024-06"],
    ["BSI Flex 2006: v1.0:2025-07", "Flex", "BSI Flex 2006 v1.0:2025-07"],
    ["BSI Flex 260: v1.0 2022-01", "Flex", "BSI Flex 260 v1.0:2022-01"],
    ["BSI Flex 45005: 1.0 2020 05", "Flex", "BSI Flex 45005 v1.0:2020-05"],
    ["BSI Flex 6228: v1:2022-03", "Flex", "BSI Flex 6228 v1:2022-03"],
    ["BSI Flex 8670: v1.0 2020-09", "Flex", "BSI Flex 8670 v1.0:2020-09"],
    # 6. colon / space print-edition code
    ["BS 1006:A02:1978", "BritishStandard", "BS 1006:A02:1978"],
    ["BS 1006:B02:1985", "BritishStandard", "BS 1006:B02:1985"],
    ["BS 1428:B2:1953", "BritishStandard", "BS 1428:B2:1953"],
    ["BS 2011:2A:1967", "BritishStandard", "BS 2011:2A:1967"],
    ["BS 2011:2Kb:1970", "BritishStandard", "BS 2011:2Kb:1970"],
    ["BS 1133:18:1955", "BritishStandard", "BS 1133:18:1955"],
    ["BS 2661:SDG:1961", "BritishStandard", "BS 2661:SDG:1961"],
    ["BS 3483:-C2:1974", "BritishStandard", "BS 3483:-C2:1974"],
    ["BS 4114 CI:1967", "BritishStandard", "BS 4114 CI:1967"],
    ["BS 2790 EQ 25:1993", "BritishStandard", "BS 2790 EQ 25:1993"],
    ["BS 9571 N/F000:1973", "BritishStandard", "BS 9571 N/F000:1973"],
    # 7. series prefixes: 3SP / 5SP / OHSAS, and the glued prefix
    ["BS 3SP 1:2013", "AerospaceStandard", "BS 3SP 1:2013"],
    ["BS 3SP 157-163:2019", "AerospaceStandard", "BS 3SP 157-163:2019"],
    ["BS 5SP 4:1944", "AerospaceStandard", "BS 5SP 4:1944"],
    ["BS OHSAS 18001:2007", "AerospaceStandard", "BS OHSAS 18001:2007"],
    ["BS OHSAS 18002:2008", "AerospaceStandard", "BS OHSAS 18002:2008"],
    ["BS L72:1952", "AerospaceStandard", "BS L 72:1952"],
    ["BS S102:1951", "AerospaceStandard", "BS S 102:1951"],
    # 8. IEC part printed in parentheses
    ["BS IEC 50(481):1996", "AdoptedInternationalStandard", "BS IEC 50-481:1996"],
    ["BS IEC 60050(111):1996", "AdoptedInternationalStandard", "BS IEC 60050-111:1996"],
    ["BS IEC 60050(121):1998", "AdoptedInternationalStandard", "BS IEC 60050-121:1998"],
    # 9. reaffirmation marker
    ["BS 381C SET:1996 (R2002)", "AerospaceStandard", "BS 381C SET:1996 (R2002)"],
    ["BS 499-2C:1999 (R12)", "BritishStandard", "BS 499-2C:1999 (R12)"],
    ["BS 5000-11:1973 (R12)", "BritishStandard", "BS 5000-11:1973 (R12)"],
    ["BS 7895:1997 (R12)", "BritishStandard", "BS 7895:1997 (R12)"],
    ["BS 857:1967 (R12)", "BritishStandard", "BS 857:1967 (R12)"],
    ["BS ISO 12640:1997 (R03)", "AdoptedInternationalStandard", "BS ISO 12640:1997 (R03)"],
    ["BS ISO/IEC 10918-1:1994 (R01)", "AdoptedInternationalStandard", "BS ISO/IEC 10918-1:1994 (R01)"],
    # 12. month-name date
    ["BS EN ISO 10993-1:June 2009", "AdoptedEuropeanNorm", "BS EN ISO 10993-1:2009-06"],
    ["BS EN ISO 10993-9:December 2009", "AdoptedEuropeanNorm", "BS EN ISO 10993-9:2009-12"],
    ["BS EN ISO 7376:August 2009", "AdoptedEuropeanNorm", "BS EN ISO 7376:2009-08"],
    # 13. revision marker
    ["BS 1048-(1R):1942", "BritishStandard", "BS 1048-(1R):1942"],
    ["BS 866-(1R)-1:1940", "BritishStandard", "BS 866-(1R)-1:1940"],
    ["BS 866-(3R):1940", "BritishStandard", "BS 866-(3R):1940"],
    # 14. CECC space-separated second number
    ["BS CECC 30201 001:1981", "AerospaceStandard", "BS CECC 30201 001:1981"],
    ["BS CECC 40101 019:1977", "AerospaceStandard", "BS CECC 40101 019:1977"],
    ["BS CECC 30401 023:1979", "AerospaceStandard", "BS CECC 30401 023:1979"],
    # 19. dotted part
    ["BS 6002.2:2007", "BritishStandard", "BS 6002.2:2007"],
    ["BS 696.1:1936", "BritishStandard", "BS 696.1:1936"],
    ["BS 3L.65:1971", "BritishStandard", "BS 3L.65:1971"],
    # 20. iteration bracket with a slash
    ["BS 1000[62/62-9]:1980", "BritishStandard", "BS 1000[62/62-9]:1980"],
    # 22. slash-separated amendment
    ["BS ISO 5593:1997/A1:2007", "ConsolidatedIdentifier", "BS ISO 5593:1997/A1:2007"],
    # 25. mixed-case letter suffix
    ["BS 381Wd:1945", "BritishStandard", "BS 381Wd:1945"],
    # 26. DD CEN/TS dotted part
    ["DD CEN/TS 13001-3.1:2004", "AdoptedEuropeanNorm", "DD CEN/TS 13001-3.1:2004"],
    # 11. comma-separated number list
    ["BS 1198, 1199 and 1200:1955", "BundledIdentifier", "BS 1198, 1199 and 1200:1955"],
    ["BS 602, 1085:1956", "BundledIdentifier", "BS 602, 1085:1956"],
    ["BS 882, 1198, 1199 and 1200:1944", "BundledIdentifier", "BS 882, 1198, 1199 and 1200:1944"],
    ["BS 1035-40, 1172-74, 1861, 1954:1964", "BundledIdentifier", "BS 1035-40, 1172-74, 1861, 1954:1964"],
    # 4.3 ADOPTION — PD IWA, BS EN ISP, the space-separated ISO/IEC/IEEE chain
    ["PD IWA 18:2016", "AdoptedInternationalStandard", "PD IWA 18:2016"],
    ["PD IWA 48:2024", "AdoptedInternationalStandard", "PD IWA 48:2024"],
    ["BS EN ISP 10611-4:1996", "AdoptedEuropeanNorm", "BS EN ISO/IEC ISP 10611-4:1996"],
    ["BS ISO IEC IEEE 8802-22:2022", "AdoptedInternationalStandard", "BS ISO/IEC/IEEE 8802-22:2022"],
    ["BS ISO/IEC IEEE 24765:2010", "AdoptedInternationalStandard", "BS ISO/IEC/IEEE 24765:2010"],
    # the AND casing of the bundle separator folds to "and"
    ["BS A 55 AND 56:1951+A3:2012", "ConsolidatedIdentifier", "BS A 55 and 56:1951+A3:2012"],
  ].freeze

  TABLE.each do |input, klass, rendered|
    it "parses #{input.inspect} as #{klass} and renders #{rendered.inspect}" do
      id = Pubid::Bsi::Identifier.parse(input)
      expect(id.class.name.split("::").last).to eq(klass)
      expect(id.to_s).to eq(rendered)
    end

    it "round-trips #{input.inspect} through to_hash" do
      id = Pubid::Bsi::Identifier.parse(input)
      hash = id.to_hash
      expect(Pubid::Bsi::Identifier.from_hash(hash).to_hash).to eq(hash)
    end

    it "renders a pubid URN for #{input.inspect}" do
      expect { Pubid::Bsi::Identifier.parse(input).to_pubid_urn }
        .not_to raise_error
    end
  end

  # A normalising parse must re-parse to itself (the canonical face is a
  # fixed point) — where the printed word folds onto the canonical one.
  TABLE.each do |input, _klass, rendered|
    next if rendered == input

    it "is a fixed point for the normalised #{input.inspect}" do
      id = Pubid::Bsi::Identifier.parse(rendered)
      expect(id.to_s).to eq(rendered)
    end
  end

  describe "the printed facets the grammar now binds" do
    it "keeps the slash supplement code" do
      id = Pubid::Bsi::Identifier.parse("BS 1374/K:1972")
      expect(id.supplement_code).to eq("K")
      expect(id.to_hash["supplement_code"]).to eq("K")
    end

    it "keeps the colon print code and its separator" do
      id = Pubid::Bsi::Identifier.parse("BS 1006:B02:1985")
      expect(id.print_code).to eq("B02")
      expect(id.print_code_sep).to eq(":")
    end

    it "keeps the space print code" do
      id = Pubid::Bsi::Identifier.parse("BS 4114 CI:1967")
      expect(id.print_code).to eq("CI")
      expect(id.print_code_sep).to eq(" ")
    end

    it "keeps the word supplement and its free-text ordinal" do
      id = Pubid::Bsi::Identifier.parse("BS 1000 Auxiliaries I(e)-1:1980")
      expect(id.supplement_word).to eq("Auxiliaries")
      expect(id.supplement_number).to eq("I(e)-1")
    end

    it "keeps the reaffirmation digits" do
      expect(Pubid::Bsi::Identifier.parse("BS 499-2C:1999 (R12)").reaffirmation_year)
        .to eq("12")
    end

    it "keeps the revision and its separator" do
      id = Pubid::Bsi::Identifier.parse("BS 1048-(1R):1942")
      expect(id.revision).to eq("1R")
      expect(id.revision_sep).to eq("-")
    end

    it "flags the dotted part face" do
      id = Pubid::Bsi::Identifier.parse("BS 6002.2:2007")
      expect(id.part).to eq("2")
      expect(id.dotted_part).to be(true)
    end

    it "flags the space-separated CECC second number" do
      id = Pubid::Bsi::Identifier.parse("BS CECC 30201 001:1981")
      expect(id.part).to eq("001")
      expect(id.space_separated_part).to be(true)
    end

    it "keeps the CECC series prefix" do
      expect(Pubid::Bsi::Identifier.parse("BS OHSAS 18001:2007").prefix).to eq("OHSAS")
    end

    it "keeps the Flex edition and month of the new date faces" do
      id = Pubid::Bsi::Identifier.parse("BSI Flex 45005: 1.0 2020 05")
      expect(id.edition).to eq("1.0")
      expect(id.to_s).to eq("BSI Flex 45005 v1.0:2020-05")
    end

    it "folds the month-name date to a month" do
      id = Pubid::Bsi::Identifier.parse("BS EN ISO 10993-1:June 2009")
      expect(id.to_s).to eq("BS EN ISO 10993-1:2009-06")
    end
  end
end
