# frozen_string_literal: true

require "spec_helper"
require "parsanol"

# The IEC title-bearing publications (pubid#830): the White Paper, the
# Trend Report, the Technology Report and the Technology and Market
# Outlook Paper number their documents by TITLE — "IEC White Paper
# AI:2018", "IEC Trend Report Smart Standards:2023",
# "IEC Technology and Market Outlook Paper MSWtE:2023" — where every
# other IEC form carries a number.
#
# The owner's ruling: the title IS the designation's number slot. The
# grammar side (pubid-grammar#184, baked below) adds a
# title_bearing_identifier alternative that captures the publication type
# in `type_with_stage` (so the class dispatch is the ordinary typed-stage
# one), the title in `title` (running up to the ":year"; a colon inside
# the title survives, because a colon is consumed only when it is NOT
# followed by the year) and the year in `date`. The builder routes
# `title` onto `number` as ONE string (pubid-ts#285 mirrors it: title →
# number when number_with_part is undefined). The render is the generic
# single-identifier one (publisher + space + type + space + number-slot +
# date), so no renderer changed; the official URN prints the title
# verbatim (lib/pubid/iec/urn_generator.rb, TITLE_BEARING_TYPE_TOKENS).
RSpec.describe "IEC title-bearing publications (pubid#830)" do
  # The 40 title-bearing records of relaton-data-iec (their primary
  # docidentifier, the published urn:iec:std: value and the record's
  # date), captured 2026-12-14.
  ATTESTED = [
    ["IEC Technology and Market Outlook Paper Artificial intelligence generated content:2025", "urn:iec:std:iec:Artificial intelligence generated content:2025-09:tmop::", "2025-09-10"],
    ["IEC Technology and Market Outlook Paper MSWtE:2023", "urn:iec:std:iec:MSWtE:2023-04:tmop::", "2023-04-11"],
    ["IEC Technology and Market Outlook Paper Multi-energy coupling system:2023", "urn:iec:std:iec:Multi-energy coupling system:2023-04:tmop::", "2023-04-25"],
    ["IEC Technology and Market Outlook Paper Smart hydropower:2025", "urn:iec:std:iec:Smart hydropower:2025-02:tmop::", "2025-02-10"],
    ["IEC Technology Report Bio-digital convergence:2024", "urn:iec:std:iec:Bio-digital convergence:2024-04:tec::", "2024-04-29"],
    ["IEC Technology Report City information modelling:2021", "urn:iec:std:iec:City information modelling:2021-12:tec::", "2021-12-01"],
    ["IEC Technology Report Cyber security:2019", "urn:iec:std:iec:Cyber security:2019-10:tec::", "2019-10-18"],
    ["IEC Technology Report Future sustainable transport:2022", "urn:iec:std:iec:Future sustainable transport:2022-07:tec::", "2022-07-05"],
    ["IEC Technology Report LVDC:2017", "urn:iec:std:iec:LVDC:2017-09:tec::", "2017-09-21"],
    ["IEC Technology Report Nanotechnology:2013", "urn:iec:std:iec:Nanotechnology:2013-10:tec::", "2013-10-01"],
    ["IEC Technology Report Ontology standards in smart cities:2023", "urn:iec:std:iec:Ontology standards in smart cities:2023-06:tec::", "2023-06-07"],
    ["IEC Technology Report Standards collaboration:2024", "urn:iec:std:iec:Standards collaboration:2024-12:tec::", "2024-12-12"],
    ["IEC Trend Report DC power distribution:2022", "urn:iec:std:iec:DC power distribution:2022-10:sttr::", "2022-10-31"],
    ["IEC Trend Report Digital healthcare:2021", "urn:iec:std:iec:Digital healthcare:2021-06:sttr::", "2021-06-02"],
    ["IEC Trend Report Emerging PV:2025", "urn:iec:std:iec:Emerging PV:2025-01:sttr::", "2025-01-28"],
    ["IEC Trend Report Industrial metaverse:2025", "urn:iec:std:iec:Industrial metaverse:2025-10:sttr::", "2025-10-15"],
    ["IEC Trend Report Relay protection for PEDGs:2025", "urn:iec:std:iec:Relay protection for PEDGs:2025-08:sttr::", "2025-08-11"],
    ["IEC Trend Report Smart sensing:2024", "urn:iec:std:iec:Smart sensing:2024-01:sttr::", "2024-01-19"],
    ["IEC Trend Report Smart Standards:2023", "urn:iec:std:iec:Smart Standards:2023-10:sttr::", "2023-10-23"],
    ["IEC Trend Report Virtual sensors:2022", "urn:iec:std:iec:Virtual sensors:2022-10:sttr::", "2022-10-28"],
    ["IEC White Paper AI:2018", "urn:iec:std:iec:AI:2018-10:White Paper::", "2018-10-23"],
    ["IEC White Paper Asset Management:2015", "urn:iec:std:iec:Asset Management:2015-10:White Paper::", "2015-10-05"],
    ["IEC White Paper Edge intelligence:2017", "urn:iec:std:iec:Edge intelligence:2017-09:White Paper::", "2017-09-26"],
    ["IEC White Paper EES:2011", "urn:iec:std:iec:EES:2011-12:White Paper::", "2011-12-01"],
    ["IEC White Paper Energy Challenge:2010", "urn:iec:std:iec:Energy Challenge:2010-09:White Paper::", "2010-09-01"],
    ["IEC White Paper Future Factory:2015", "urn:iec:std:iec:Future Factory:2015-10:White Paper::", "2015-10-05"],
    ["IEC White Paper GEI:2016", "urn:iec:std:iec:GEI:2016-10:White Paper::", "2016-10-10"],
    ["IEC White Paper IoT Platform:2016", "urn:iec:std:iec:IoT Platform:2016-10:White Paper::", "2016-10-10"],
    ["IEC White Paper IoT:WSN:2014", "urn:iec:std:iec:IoT:WSN:2014-11:White Paper::", "2014-11-01"],
    ["IEC White Paper Microgrids:2014", "urn:iec:std:iec:Microgrids:2014-03:White Paper::", "2014-03-01"],
    ["IEC White Paper MVDC grids:2025", "urn:iec:std:iec:MVDC grids:2025-09:White Paper::", "2025-09-12"],
    ["IEC White Paper Power semiconductors:2023", "urn:iec:std:iec:Power semiconductors:2023-10:White Paper::", "2023-10-21"],
    ["IEC White Paper QIT:2021", "urn:iec:std:iec:QIT:2021-10:White Paper::", "2021-10-20"],
    ["IEC White Paper RE-EES:2012", "urn:iec:std:iec:RE-EES:2012-10:White Paper::", "2012-10-01"],
    ["IEC White Paper Safety in the future:2020", "urn:iec:std:iec:Safety in the future:2020-11:White Paper::", "2020-11-09"],
    ["IEC White Paper Semantic interoperability:2019", "urn:iec:std:iec:Semantic interoperability:2019-10:White Paper::", "2019-10-18"],
    ["IEC White Paper Smart Cities:2014", "urn:iec:std:iec:Smart Cities:2014-11:White Paper::", "2014-11-01"],
    ["IEC White Paper Stable grid:2018", "urn:iec:std:iec:Stable grid:2018-10:White Paper::", "2018-10-23"],
    ["IEC White Paper Virtualizing power systems:2024", "urn:iec:std:iec:Virtualizing power systems:2024-10:White Paper::", "2024-10-15"],
    ["IEC White Paper Zero carbon power system:2022", "urn:iec:std:iec:Zero carbon power system:2022-10:White Paper::", "2022-10-04"],
  ].freeze

  # One row per publication type: the class it builds, the token its
  # published URN carries in the type slot, and the title it holds.
  TYPES = {
    "IEC White Paper AI:2018" =>
      [Pubid::Iec::Identifiers::WhitePaper, "White Paper", "AI"],
    "IEC Trend Report Smart Standards:2023" =>
      [Pubid::Iec::Identifiers::SocietalTechnologyTrendReport, "sttr", "Smart Standards"],
    "IEC Technology Report LVDC:2017" =>
      [Pubid::Iec::Identifiers::TechnologyReport, "tec", "LVDC"],
    "IEC Technology and Market Outlook Paper MSWtE:2023" =>
      [Pubid::Iec::Identifiers::TechnologyAndMarketOutlookPaper, "tmop", "MSWtE"],
  }.freeze

  describe "the vendored artifact" do
    let(:envelope) do
      Parsanol::PARG::Artifact.load(Pubid::Parg::Artifact.path_for(:iec)).envelope
    end

    it "is the pubid-grammar bake (the #196 doubled-slash round) at parsanol 1.5.1.0" do
      expect(envelope["compiler_version"]).to eq("1.5.1.0")
      # pubid-grammar feat/index-gap-wave, the #187 bake that widens the
      # grammar the #184 title-bearing rules ride on, carries the flywheel's
      # committee publisher tokens (#188's faces) and the wave families — re-vendored with the
      # index-gap wave and verified byte-identical to the grammar repo's
      # artifacts/iec.json. A rebake on another toolchain changes the
      # checksum; re-vendor instead.
      # pubid-grammar#209 (the abbreviated consolidated-edition tail,
      # pubid#933) re-baked the artifact; re-vendored byte-identical.
      # The residual-faces bake (pubid#919: the consolidated-edition range
      # "Cons Ed 1-2" and the "60076-57:129" double part) re-baked it again.
      expect(envelope["source_hash"])
        .to eq("29adfebc2ecb0cabd7f969aceddeaf9dfa45c34dd8c3a67ec13342cc1fb0c886")
      expect(envelope["checksum"])
        .to eq("sha256:04812c05ff9e7a7684e98819f274ebb8fa2a74e33b499922cd106fddd8de362d")
    end

    it "vendors the typed-stage table row grammar #184 added" do
      table = File.read(Pubid::Parg::Artifact::TABLES_DIR + "/iec_typed_stages.yaml")

      expect(table).to include('- abbr: "Technology and Market Outlook Paper"')
    end
  end

  describe "the bound captures" do
    it "captures the type, the title and the year — no number" do
      expect(Pubid::Parg::Model.bound(:iec, "IEC White Paper AI:2018"))
        .to eq(publisher: "IEC", date: "2018",
               type_with_stage: "White Paper", title: "AI")
    end

    it "keeps an inner colon of the title out of the date anchor" do
      expect(Pubid::Parg::Model.bound(:iec, "IEC White Paper IoT:WSN:2014"))
        .to eq(publisher: "IEC", date: "2014",
               type_with_stage: "White Paper", title: "IoT:WSN")
    end
  end

  describe "parse, render and the stored hash" do
    TYPES.each do |input, (klass, _token, title)|
      context input do
        let(:id) { Pubid::Iec.parse(input) }
        let(:back) { Pubid::Iec::Identifier.from_hash(id.to_hash) }

        it "builds #{klass.name.split('::').last}" do
          expect(id).to be_a(klass)
        end

        it "holds the whole title in the number slot, with no part" do
          expect(id.number).to eq(title)
          expect(id.part).to be_nil
          expect(id.subpart).to be_nil
          expect(id.date.year).to eq(input[-4, 4])
          expect(id.date.month).to be_nil
        end

        it "renders back byte-exactly" do
          expect(id.to_s).to eq(input)
        end

        it "serializes the title under the number key" do
          expect(id.to_hash).to eq("_type" => klass.polymorphic_name,
                                   "number" => id.number, "year" => id.date.year)
        end

        it "is == its from_hash(to_hash) round trip" do
          expect(back).to eq(id)
          expect(back.to_s).to eq(input)
        end

        it "re-parses its own render to the same identifier" do
          expect(Pubid::Iec.parse(id.to_s)).to eq(id)
        end
      end
    end

    it "never splits a dashed title into a number and a part" do
      id = Pubid::Iec.parse("IEC White Paper RE-EES:2012")

      expect(id.number).to eq("RE-EES")
      expect(id.part).to be_nil
    end

    it "keeps the inner colon of a title" do
      id = Pubid::Iec.parse("IEC White Paper IoT:WSN:2014")

      expect(id.number).to eq("IoT:WSN")
      expect(id.to_s).to eq("IEC White Paper IoT:WSN:2014")
    end

    it "keeps a title's spaces and case" do
      id = Pubid::Iec.parse("IEC Trend Report DC power distribution:2022")

      expect(id.number).to eq("DC power distribution")
      expect(id.to_s).to eq("IEC Trend Report DC power distribution:2022")
    end

    it "drops the publisher under with_publisher: false like every type" do
      expect(Pubid::Iec.parse("IEC White Paper AI:2018").to_s(with_publisher: false))
        .to eq("White Paper AI:2018")
    end

    it "decodes the French publisher spelling to the canonical render" do
      expect(Pubid::Iec.parse("CEI White Paper AI:2018").to_s)
        .to eq("IEC White Paper AI:2018")
    end

    it "keeps the edition and the language on their third-part slots" do
      id = Pubid::Iec.parse("IEC White Paper AI:2018 ED1(en)")

      expect(id.to_s).to eq("IEC White Paper AI:2018 ED1(en)")
      expect(Pubid::Iec.parse(id.to_s)).to eq(id)
    end

    it "builds the same document as the dateless generic face" do
      # "IEC White Paper AI" carried no date, so it never met the
      # title-bearing rule: the generic route (typed stage + number) has
      # always built it, onto the same class and the same number slot the
      # title-bearing rule fills. The two routes agree.
      dated = Pubid::Iec.parse("IEC White Paper AI:2018")
      dated.date = nil
      dateless = Pubid::Iec.parse("IEC White Paper AI")

      expect(dateless).to eq(dated)
      expect(dateless.to_hash).to eq("_type" => "pubid:iec:white-paper", "number" => "AI")
    end
  end

  describe "the Technology and Market Outlook Paper class" do
    let(:klass) { Pubid::Iec::Identifiers::TechnologyAndMarketOutlookPaper }
    let(:typed_stage) { klass::TYPED_STAGES.first }

    it "is a Base single-kind identifier with one published typed stage" do
      expect(klass.superclass).to eq(Pubid::Iec::Identifiers::Base)
      expect(klass::TYPED_STAGES.length).to eq(1)
      expect(typed_stage.stage_code.to_s).to eq("published")
      expect(typed_stage.type_code.to_s).to eq("tmop")
      expect(typed_stage.code.to_s).to eq("tmop")
      expect(typed_stage.abbr).to eq(["Technology and Market Outlook Paper"])
      expect(typed_stage.name).to eq("Technology and Market Outlook Paper")
      expect(typed_stage.harmonized_stages).to eq(%w[60.00 60.60])
    end

    it "declares its type under the tmop key" do
      expect(klass.type[:key]).to eq(:tmop)
      expect(klass.type[:title]).to eq("Technology and Market Outlook Paper")
    end

    it "is registered in the flavor's type and stage lookups" do
      expect(Pubid::Iec.identifier_types).to include(klass)
      expect(Pubid::Iec.locate_type("tmop")).to eq(klass)
      expect(Pubid::Iec.locate_stage("Technology and Market Outlook Paper"))
        .to eq(typed_stage)
      expect(Pubid::Iec.all_typed_stages).to include(typed_stage)
    end

    it "is in the polymorphic type map under its own _type" do
      expect(Pubid::Iec::Identifier::IEC_TYPE_MAP)
        .to include("pubid:iec:technology-and-market-outlook-paper" => klass.name)
      expect(klass.polymorphic_name)
        .to eq("pubid:iec:technology-and-market-outlook-paper")
    end

    it "defaults an omitted stage to its published typed stage" do
      id = klass.new(number: "MSWtE", date: Pubid::Components::Date.new(year: "2023"))

      expect(id.to_s).to eq("IEC Technology and Market Outlook Paper MSWtE:2023")
      expect(id.typed_stage).to eq(klass.published_typed_stage)
    end
  end

  describe "the official URN follows the published form" do
    # The docidentifier carries the year only; the published URN carries
    # the publication month, which the record holds in its own date
    # element — so the month is set on the parsed date from the record.
    def with_record_date(docid)
      _docid, _urn, date = ATTESTED.find { |row| row.first == docid }
      id = Pubid::Iec.parse(docid)
      id.date = Pubid::Components::Date.new(year: date[0, 4], month: date[5, 2])
      id
    end

    ATTESTED.each do |docid, urn, _date|
      it "emits #{urn.inspect}" do
        expect(with_record_date(docid).to_urn).to eq(urn)
      end
    end

    it "prints the title verbatim: case, spaces and inner colons kept" do
      expect(with_record_date("IEC White Paper IoT:WSN:2014").to_urn)
        .to eq("urn:iec:std:iec:IoT:WSN:2014-11:White Paper::")
      expect(with_record_date("IEC Trend Report DC power distribution:2022").to_urn)
        .to eq("urn:iec:std:iec:DC power distribution:2022-10:sttr::")
      expect(with_record_date("IEC Technology and Market Outlook Paper MSWtE:2023").to_urn)
        .to eq("urn:iec:std:iec:MSWtE:2023-04:tmop::")
    end

    it "carries each type's own token in the type slot" do
      {
        "IEC White Paper AI:2018" => "White Paper",
        "IEC Trend Report Smart Standards:2023" => "sttr",
        "IEC Technology Report LVDC:2017" => "tec",
        "IEC Technology and Market Outlook Paper MSWtE:2023" => "tmop",
      }.each do |docid, token|
        expect(with_record_date(docid).to_urn).to end_with(":#{token}::")
      end
    end

    it "lower-cases the authority and every slot after the type slot" do
      id = with_record_date("IEC White Paper AI:2018")
      id.edition = Pubid::Components::Edition.new(number: "1")
      id.languages = [Pubid::Components::Language.new(code: "EN")]

      expect(id.to_urn).to eq("urn:iec:std:iec:AI:2018-10:White Paper:ed-1:en")
    end

    it "carries the year alone when no month is known" do
      expect(Pubid::Iec.parse("IEC White Paper AI:2018").to_urn)
        .to eq("urn:iec:std:iec:AI:2018:White Paper::")
    end

    it "leaves every other document's URN lower-case" do
      expect(Pubid::Iec.parse("IEC 60050-102:2007").to_urn)
        .to eq("urn:iec:std:iec:60050-102:2007:::")
      expect(Pubid::Iec.parse("IEC TR 61000-3-13:2008").to_urn)
        .to eq("urn:iec:std:iec:61000-3-13:2008:tr::")
    end
  end

  describe "the pubid-scheme URN needs no new atom" do
    # The title is the number, so the positional core carries it and the
    # path-safe escaping encodes its spaces and inner colon.
    {
      "IEC White Paper AI:2018" => "urn:pubid:iec:wp:AI:year-2018",
      "IEC White Paper IoT:WSN:2014" => "urn:pubid:iec:wp:IoT~3AWSN:year-2014",
      "IEC White Paper Zero carbon power system:2022" =>
        "urn:pubid:iec:wp:Zero~20carbon~20power~20system:year-2022",
      "IEC Trend Report Smart sensing:2024" =>
        "urn:pubid:iec:sttr:Smart~20sensing:year-2024",
      "IEC Technology Report Bio-digital convergence:2024" =>
        "urn:pubid:iec:tr2:Bio-digital~20convergence:year-2024",
      "IEC Technology and Market Outlook Paper MSWtE:2023" =>
        "urn:pubid:iec:tmop:MSWtE:year-2023",
    }.each do |input, urn|
      it "emits #{urn.inspect}" do
        id = Pubid::Iec.parse(input)

        expect(id.to_pubid_urn).to eq(urn)
        expect(Pubid.parse_urn(urn).to_hash).to eq(id.to_hash)
      end
    end
  end

  describe "the faces the grammar keeps closed" do
    # The title-bearing face is anchored on the bare ":year" — the
    # docidentifiers carry no month (0 of the 40 records) — so a month on
    # the text face has no attested spelling and stays raising.
    it "raises for a year-month date on the text face" do
      expect { Pubid::Iec.parse("IEC Trend Report Smart sensing:2024-01") }
        .to raise_error(Pubid::Errors::ParseError)
    end

    it "raises for the bare publication type with no title" do
      ["IEC White Paper", "IEC Trend Report", "IEC Technology Report",
       "IEC Technology and Market Outlook Paper"].each do |input|
        expect { Pubid::Iec.parse(input) }
          .to raise_error(Pubid::Errors::ParseError)
      end
    end
  end
end
