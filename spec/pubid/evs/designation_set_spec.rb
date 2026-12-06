# frozen_string_literal: true

require "spec_helper"

# The EVS designation set of pubid#822. The rows are the real printed
# designations of the EVS corpus (metanorma/mn-samples-evs-private,
# inventory.yaml `designation`), written out here explicitly rather than
# read from the corpus: the corpus is licensed and private, and a spec row
# has to be reviewable in this repository.
#
#   EVS-EN …                               EN adoption of a CEN publication
#   EVS-EN ISO … / EVS-EN ISO/IEC … / EVS-EN IEC …
#                                          EN adoption of an ISO/IEC text
#   EVS-ISO … / EVS-IEC … / EVS-ISO/IEC …  direct international adoption
#   EVS …                                  original Estonian standard
#
# with the amendment ("/A1:2024"), consolidated ("+A1:2024") and
# corrigendum ("/AC:2018") faces carried on the adopted text.
module EvsDesignationSetSpec
  NATIONAL = Pubid::Evs::Identifiers::NationalAdoption
  INTERNATIONAL = Pubid::Evs::Identifiers::InternationalAdoption
  ESTONIAN = Pubid::Evs::Identifiers::EstonianStandard

  # EN adoptions of CEN/CENELEC publications. The 61000-4-11 edition has an
  # empty `designation` in the inventory; its printed form is its `base`.
  EN_ADOPTIONS = [
    "EVS-EN 18216:2026",
    "EVS-EN 18219:2026",
    "EVS-EN 18220:2026",
    "EVS-EN 18221:2026",
    "EVS-EN 18222:2026",
    "EVS-EN 18223:2026",
    "EVS-EN 60068-2-30:2006",
    "EVS-EN 60068-2-78:2013",
    "EVS-EN 60068-3-4:2003",
    "EVS-EN 61000-4-2:2009",
    "EVS-EN 61000-4-3:2006",
    "EVS-EN 61000-4-5:2014+A1:2017",
    "EVS-EN 61000-4-6:2014",
    "EVS-EN 61000-4-11:2004+A1:2017",
    "EVS-EN 61000-4-29:2002",
    "EVS-EN 61000-6-1:2007",
    "EVS-EN 61000-6-2:2006",
  ].freeze

  # EN adoptions of IEC texts.
  EN_IEC_ADOPTIONS = [
    "EVS-EN IEC 60068-2-30:2025",
    "EVS-EN IEC 60068-2-78:2025",
    "EVS-EN IEC 60068-3-4:2023",
    "EVS-EN IEC 61000-4-11:2020",
    "EVS-EN IEC 61000-4-2:2025",
    "EVS-EN IEC 61000-4-29:2026",
    "EVS-EN IEC 61000-4-3:2020",
    "EVS-EN IEC 61000-4-6:2023",
    "EVS-EN IEC 61000-6-1:2019",
    "EVS-EN IEC 61000-6-2:2019",
  ].freeze

  # EN adoptions of ISO and ISO/IEC texts, with every supplement face the
  # corpus prints. The 13485 corrigendum edition has an empty `designation`
  # in the inventory; its printed form is its `base`.
  EN_ISO_ADOPTIONS = [
    "EVS-EN ISO 14001:2015",
    "EVS-EN ISO 14001:2026",
    "EVS-EN ISO 22301:2014",
    "EVS-EN ISO 22301:2019/A1:2024",
    "EVS-EN ISO 45001:2023",
    "EVS-EN ISO 45001:2023/A1:2024",
    "EVS-EN ISO 50001:2011",
    "EVS-EN ISO 50001:2018",
    "EVS-EN ISO 9001:2015",
    "EVS-EN ISO 9001:2026",
    "EVS-EN ISO 13485:2016/AC:2018",
    "EVS-EN ISO/IEC 27001:2017",
    "EVS-EN ISO/IEC 27001:2023/A1:2024",
    "EVS-EN ISO/IEC 27001:2023+A1:2024",
    "EVS-EN ISO/IEC 27017:2026",
    "EVS-EN ISO/IEC 27701:2025",
  ].freeze

  # Direct international adoptions: the amendment and corrigendum faces are
  # carried by the EVS identifier itself (no CEN spine consumes them).
  INTERNATIONAL_ADOPTIONS = [
    "EVS-ISO 28000:2022",
    "EVS-ISO 28000:2022+A1:2024",
    "EVS-ISO 28000:2022/A1:2024",
    "EVS-ISO 30301:2019",
    "EVS-ISO 30301:2019/A1:2024",
    "EVS-ISO 30401:2019",
    "EVS-ISO 37001:2018",
    "EVS-ISO 45001:2018",
    "EVS-ISO/IEC 20000-1:2013",
  ].freeze

  # Original Estonian standards ("EVS 839:2022" is the issue's example; the
  # 900-series rows are the catalogue examples of the pass fixtures).
  ESTONIAN_STANDARDS = [
    "EVS 839:2022",
    "EVS 906:2026",
    "EVS 945:2023",
  ].freeze

  # designation => the identifier class it parses into.
  CORPUS_DESIGNATIONS = [
    [EN_ADOPTIONS, NATIONAL],
    [EN_IEC_ADOPTIONS, NATIONAL],
    [EN_ISO_ADOPTIONS, NATIONAL],
    [INTERNATIONAL_ADOPTIONS, INTERNATIONAL],
    [ESTONIAN_STANDARDS, ESTONIAN],
  ].flat_map { |designations, klass| designations.map { |d| [d, klass] } }
    .to_h.freeze

  # The URNs of the forms this issue adds: the joint ISO/IEC organization
  # and the supplement faces of a direct adoption.
  NEW_FORM_URNS = {
    "EVS-ISO/IEC 20000-1:2013" => "urn:evs:iso-iec:20000-1:2013",
    "EVS-ISO 28000:2022+A1:2024" => "urn:evs:iso:28000:2022:plus:amd:1:2024",
    "EVS-ISO 28000:2022/A1:2024" => "urn:evs:iso:28000:2022:amd:1:2024",
    "EVS-ISO 30301:2019/A1:2024" => "urn:evs:iso:30301:2019:amd:1:2024",
    "EVS-EN ISO 13485:2016/AC:2018" => "urn:evs:en:iso:13485:2016:cor:2018",
    "EVS-EN ISO/IEC 27001:2023+A1:2024" =>
      "urn:evs:en:iso-iec:27001:2023:plus:amd:1:2024",
  }.freeze
end

RSpec.describe "the EVS designation set (pubid#822)" do
  describe "the corpus designations" do
    EvsDesignationSetSpec::CORPUS_DESIGNATIONS.each do |designation, klass|
      it "parses #{designation} and renders it back" do
        identifier = Pubid::Evs::Identifier.parse(designation)

        expect(identifier).to be_a(klass)
        expect(identifier.to_s).to eq(designation)
        # parsing the rendering reproduces the identifier (idempotent parse)
        expect(Pubid::Evs::Identifier.parse(identifier.to_s)).to eq(identifier)
      end
    end
  end

  describe "the global dispatcher" do
    EvsDesignationSetSpec::CORPUS_DESIGNATIONS.each_key do |designation|
      it "routes #{designation} to the EVS flavor" do
        resolved = Pubid.parse(designation)

        expect(resolved).to be_a(Pubid::Evs::Identifier)
        expect(resolved.to_s).to eq(designation)
      end
    end

    it "does not claim the bare international designation" do
      # the joint form is the IEC flavor's by the dispatcher's own order;
      # the point here is only that it is not an EVS identifier
      expect(Pubid.parse("ISO 28000:2022")).to be_a(Pubid::Iso::Identifier)
      expect(Pubid.parse("ISO 28000:2022")).not_to be_a(Pubid::Evs::Identifier)
      expect(Pubid.parse("ISO/IEC 20000-1:2013")).not_to be_a(Pubid::Evs::Identifier)
    end
  end

  describe "the uniform parent accessor" do
    {
      "EVS-EN 60068-2-30:2006" => "60068",
      "EVS-EN IEC 61000-4-2:2025" => "61000",
      "EVS-EN ISO 13485:2016/AC:2018" => "13485",
      "EVS-ISO/IEC 20000-1:2013" => "20000",
      "EVS-ISO 28000:2022+A1:2024" => "28000",
      "EVS 839:2022" => "839",
    }.each do |designation, number|
      it "keys #{designation} under #{number}" do
        identifier = Pubid::Evs::Identifier.parse(designation)

        expect(identifier.root.number.to_s).to eq(number)
      end
    end
  end

  describe "serialization" do
    it "round-trips every designation through its URN" do
      designations = EvsDesignationSetSpec::CORPUS_DESIGNATIONS.keys

      failures = designations.filter_map do |designation|
        urn = Pubid::Evs::Identifier.parse(designation).to_urn
        back = Pubid.parse(urn, format: :urn)
        next if back.to_s == designation && back.to_urn == urn

        { designation: designation, urn: urn, back: back.to_s }
      end

      expect(failures).to be_empty,
                          "URN round-trip failures: #{failures.inspect}"
    end

    it "round-trips every designation through its hash" do
      designations = EvsDesignationSetSpec::CORPUS_DESIGNATIONS.keys

      failures = designations.filter_map do |designation|
        identifier = Pubid::Evs::Identifier.parse(designation)
        back = Pubid.from_hash(identifier.to_hash)
        next if back == identifier && back.to_s == designation

        { designation: designation, back: back.to_s }
      end

      expect(failures).to be_empty,
                          "hash round-trip failures: #{failures.inspect}"
    end
  end

  describe "the URN of the new forms" do
    EvsDesignationSetSpec::NEW_FORM_URNS.each do |designation, urn|
      it "generates #{urn} from #{designation}" do
        expect(Pubid::Evs::Identifier.parse(designation).to_urn).to eq(urn)
      end

      it "parses #{urn} back to #{designation}" do
        expect(Pubid::Evs::UrnParser.new.parse_urn(urn).to_s).to eq(designation)
      end
    end
  end

  describe "a direct international adoption" do
    it "carries the joint ISO/IEC organization" do
      identifier = Pubid::Evs::Identifier.parse("EVS-ISO/IEC 20000-1:2013")

      expect(identifier.intl_org).to eq("ISO/IEC")
      expect(identifier.number).to eq("20000")
      expect(identifier.part).to eq("1")
      expect(identifier.year).to eq("2013")
    end

    it "reads the joint org before ISO (ordered choice is decisive)" do
      expect(Pubid::Evs::Identifier.parse("EVS-ISO 28000:2022").intl_org)
        .to eq("ISO")
      expect(Pubid::Evs::Identifier.parse("EVS-IEC 62368-1:2020").intl_org)
        .to eq("IEC")
    end

    # No CEN spine consumes these on a direct adoption: they are items of
    # the EVS-level supplement list, rendered after the adopted text.
    describe "the supplement faces it carries itself" do
      it "reads the consolidated amendment" do
        supplement = Pubid::Evs::Identifier
                     .parse("EVS-ISO 28000:2022+A1:2024").supplements.first

        expect(supplement.separator).to eq("+")
        expect(supplement.kind).to eq("A")
        expect(supplement.number).to eq("1")
        expect(supplement.year).to eq("2024")
      end

      it "reads the amendment alone" do
        supplement = Pubid::Evs::Identifier
                     .parse("EVS-ISO 28000:2022/A1:2024").supplements.first

        expect(supplement.separator).to eq("/")
        expect(supplement.kind).to eq("A")
        expect(supplement.number).to eq("1")
        expect(supplement.year).to eq("2024")
      end

      it "reads the consolidated corrigendum" do
        supplement = Pubid::Evs::Identifier
                     .parse("EVS-ISO 28000:2022+AC:2024").supplements.first

        expect(supplement.separator).to eq("+")
        expect(supplement.kind).to eq("AC")
        expect(supplement.year).to eq("2024")
      end

      it "reads the corrigendum alone" do
        supplement = Pubid::Evs::Identifier
                     .parse("EVS-ISO 28000:2022/AC:2024").supplements.first

        expect(supplement.separator).to eq("/")
        expect(supplement.kind).to eq("AC")
        expect(supplement.year).to eq("2024")
      end
    end

    it "keeps the AMD spelling on a direct adoption" do
      expect(Pubid::Evs::Identifier.parse("EVS-ISO 28000:2022 AMD1:2024").to_s)
        .to eq("EVS-ISO 28000:2022 AMD1:2024")
    end

    it "rejects the space-separated A amendment (the space is AMD's alone)" do
      expect { Pubid::Evs::Identifier.parse("EVS-ISO 28000:2022 A1:2024") }
        .to raise_error(Pubid::Errors::ParseError)
    end
  end

  describe "the direct CEN and CENELEC adoption prefixes" do
    # The corpus carries no direct CEN or CLC edition (every European
    # adoption in it goes through EN), so these rows pin the printed
    # prefixes the issue lists on documents of those types, rather than
    # corpus designations.
    {
      "EVS-CEN 123:2020" => { publisher: "CEN", copublishers: [] },
      "EVS-CLC 456:2020" => { publisher: "CLC", copublishers: [] },
      "EVS-CEN/CLC 1:2020" => { publisher: "CEN", copublishers: ["CLC"] },
    }.each do |designation, expected|
      it "round-trips #{designation} as a national adoption" do
        identifier = Pubid::Evs::Identifier.parse(designation)

        expect(identifier).to be_a(Pubid::Evs::Identifiers::NationalAdoption)
        expect(identifier.to_s).to eq(designation)
        expect(identifier.base.publisher.to_s).to eq(expected[:publisher])

        copublishers = Array(identifier.base.copublishers).map(&:to_s)
        expect(copublishers).to eq(expected[:copublishers])
      end
    end
  end

  describe "an original Estonian standard" do
    it "parses EVS 839:2022" do
      identifier = Pubid::Evs::Identifier.parse("EVS 839:2022")

      expect(identifier).to be_a(Pubid::Evs::Identifiers::EstonianStandard)
      expect(identifier.number).to eq("839")
      expect(identifier.year).to eq("2022")
      expect(identifier.to_s).to eq("EVS 839:2022")
      expect(identifier.to_urn).to eq("urn:evs:839:2022")
    end
  end
end
