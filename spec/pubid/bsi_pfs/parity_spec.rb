# frozen_string_literal: true

# The bsi_pfs parity gate (pubid/pubid#706 §4): the PFS-compiled
# module-composition flavor `bsi_pfs` versus the coded `Pubid::Bsi` over
# the FULL bsi corpus (1,644 payload rows, every payload file). This is
# the FIRST module-composition proof flavor — the composition is the
# module library (national.prefix + en.overlay over the iso/iec inners),
# and the measurement is the honest boundary of what that composition
# absorbs today. Drift is a defect in the DEFINITION
# (pubid-grammar's definitions/bsi.pfs) or the compiler — never a reason
# to relax an expectation here.
#
# MEASURED LEDGER (pubid-testsuite#190 re-measure of the 1,644-row
# corpus; parsanol 1.5.1.0; grammar main with the #190 declaration
# surfaces — the `wrapper:`/`select:` types, value-mapped columns, the
# padded integer month, the supplement suffix face, the string edition
# column, the adopted chain folds and the reaffirmation stop):
#
#   absorbed    1,040 / 1,644 — byte parity on every identity surface
#               (class, to_s, to_hash, to_urn, to_pubid_urn,
#               to_mr_string) plus from_hash round-trip: the plain BS
#               face with its print/supplement-code and widened-part
#               columns (359), the adoption wrappers with the uniform
#               `base` slot including the spaced chain folds, CISPR TR /
#               IWA leads and the reaffirmation on the wrapper (aen 280,
#               ais 95), the typed trio (PAS 56 / PD 74 / DD 13 / TS 3),
#               the marker-less consolidated bundles and their AMD
#               suffix members (86), the addendum wrapper (21), Flex
#               (30), Index (13), TestMethod (6), the face-only
#               standalone amendments (4) and the draft face (13).
#   classified  1 — the pinned pre-existing consolidated divergence
#               ("BS ISO 5593:1997/A1:2007": class + to_hash +
#               to_pubid_urn + to_mr_string).
#   unabsorbed  603 — rows outside the composition surface, rejected
#               (ParseError, never a wrong class): the fail-closed coded
#               families (aerospace 373, bundled identifier 38,
#               supplement document 33, consolidated residue 27, expert
#               commentary 25, national annex 18, detailed specification
#               16, method 14, section 11, disc 9, committee document 6,
#               value-added publication 6, BritishStandard residue 20,
#               published-document residue 3, explanatory supplement 1,
#               supplementary index 1, set 1, addendum residue 1) and the
#               declared shapes (the second_number slash column, the
#               dotted part, the revision facets, the bracket part, the
#               CISPR aerospace routing, the parenthetical suffixes).
#               Every family's fail-closed reason is recorded in
#               pubid-grammar's definitions/bsi.pfs header (the
#               issue-#151 tier-B/C ledger).
#
# A row the compiled flavor does NOT absorb fails nothing here — it sits
# in the ledger below, pinned per payload file, so a corpus addition or
# a regression turns red and forces a conscious ledger update. An
# absorbed row losing parity, a classified row changing its divergence
# signature, or an unabsorbed row starting to parse all fail this spec.

require "spec_helper"
require "pubid/conformance"

RSpec.describe "Pubid::BsiPfs parity with the coded Pubid::Bsi" do
  corpus_repo = ENV.fetch("PUBID_TESTSUITE_PATH",
                          File.expand_path("../../../../pubid-testsuite",
                                           __dir__))
  corpus_dir = File.join(corpus_repo, "tests")
  corpus_present = File.directory?(File.join(corpus_dir, "bsi"))
  before do
    skip "pubid-testsuite corpus absent" unless corpus_present
    Pubid.eager_load_flavors!
  end

  files = if corpus_present
            Dir[File.join(corpus_dir, "bsi", "*.yaml")]
              .reject { |p| File.basename(p).start_with?("_") }.sort
          else
            []
          end

  # The surfaces the coded flavor exposes and the compiled one must
  # match (or consciously diverge, per the ledger).
  BSI_PFS_SURFACES = %i[to_s to_hash to_urn to_pubid_urn to_mr_string].freeze

  safe_call = lambda do |id, meth|
    id.public_send(meth)
  rescue StandardError
    "RAISE:#{::Pubid::Errors::InvalidInputError}"
  end

  # rows grouped per payload file: absorbed / classified (signature →
  # rows) / unabsorbed — the signature names the surfaces that diverge,
  # so a regression that CHANGES a divergence reports WHERE.
  measured = Hash.new do |h, k|
    h[k] = { absorbed: [], classified: Hash.new { |hh, kk| hh[kk] = [] },
             unabsorbed: [], coded_error: [] }
  end
  files.each do |path|
    fname = File.basename(path, ".yaml")
    Pubid::Conformance::Corpus.load_file(path).each do |test_case|
      next if test_case.review? || test_case.quarantined? || test_case.error_case?

      input = test_case.representations.human
      coded = begin
        Pubid::Bsi.parse(input)
      rescue StandardError => e
        measured[fname][:coded_error] << [test_case.id, input,
                                          e.class.name.split("::").last].freeze
        next
      end

      pfs = begin
        Pubid::BsiPfs.parse(input)
      rescue Pubid::Errors::ParseError
        measured[fname][:unabsorbed] << [test_case.id, input].freeze
        next
      rescue StandardError => e
        measured[fname][:unabsorbed] << [test_case.id, input,
                                         "NON-PARSE-ERROR:#{e.class.name.split('::').last}"].freeze
        next
      end

      diffs = BSI_PFS_SURFACES.filter_map do |m|
        safe_call.call(pfs, m) == safe_call.call(coded, m) ? nil : m
      end
      class_diverged = pfs.class.name.split("::").last !=
                       coded.class.name.split("::").last

      if diffs.empty? && !class_diverged
        measured[fname][:absorbed] << test_case
      else
        signature = ([class_diverged ? "class" : nil] + diffs).compact.join("+")
        measured[fname][:classified][signature] << test_case
      end
    end
  end

  # Per-row gates: byte parity on every surface where absorbed; the
  # pinned divergence signature where classified; rejection where
  # unabsorbed.
  measured.each do |fname, groups|
    groups[:absorbed].each do |test_case|
      input = test_case.representations.human

      it "[#{fname}] #{test_case.id} (#{input.inspect}) agrees byte-for-byte " \
         "with the coded flavor on every identity surface" do
        coded = Pubid::Bsi.parse(input)
        pfs = Pubid::BsiPfs.parse(input)

        expect(pfs.class).not_to eq(coded.class)
        expect(pfs.class.name.split("::").last)
          .to eq(coded.class.name.split("::").last)
        expect(pfs.to_s).to eq(coded.to_s)
        expect(pfs.to_hash).to eq(coded.to_hash)
        expect(pfs.to_urn).to eq(coded.to_urn)
        expect(pfs.to_pubid_urn).to eq(coded.to_pubid_urn)
        # through the measurement's own lens: a surface that RAISES is
        # part of the identity contract too (the coded BSI mr_edition
        # raises on the wrappers' String edition — pinned behavior), so
        # parity means the same value OR the same raise on both sides
        expect(safe_call.call(pfs, :to_mr_string))
          .to eq(safe_call.call(coded, :to_mr_string))
      end

      it "[#{fname}] #{test_case.id} round-trips through its own from_hash" do
        pfs = Pubid::BsiPfs.parse(input)
        expect(Pubid::BsiPfs::Identifier.from_hash(pfs.to_hash)).to eq(pfs)
      end
    end

    groups[:classified].each do |signature, rows|
      rows.each do |test_case|
        input = test_case.representations.human
        prints_input = !signature.split("+").include?("to_s")

        it "[#{fname}] #{test_case.id} (#{input.inspect}) parses with the " \
           "printed face and the pinned #{signature.inspect} divergence" do
          coded = Pubid::Bsi.parse(input)
          pfs = Pubid::BsiPfs.parse(input)

          if signature.split("+").include?("class")
            expect(pfs.class.name.split("::").last)
              .not_to eq(coded.class.name.split("::").last)
          else
            expect(pfs.class.name.split("::").last)
              .to eq(coded.class.name.split("::").last)
          end
          expect(pfs.to_s).to eq(coded.to_s) if prints_input
          actual = BSI_PFS_SURFACES.filter_map do |m|
            safe_call.call(pfs, m) == safe_call.call(coded, m) ? nil : m
          end
          # the signature is the class divergence + the diverging
          # surfaces; the surface list measured here carries the latter
          surface_signature = signature.split("+").reject { |t| t == "class" }.join("+")
          expect(actual.join("+")).to eq(surface_signature)
        end
      end
    end

    groups[:unabsorbed].each do |row|
      input = row[1]
      wrong_class = row[2].to_s.start_with?("NON-PARSE-ERROR")

      it "[#{fname}] #{row[0]} (#{input.inspect}) stays outside the declared " \
         "surface" do
        # the compiled flavor must not accept what its model cannot
        # represent — accepting without representing is the silent
        # failure this harness exists to prevent; the rejection is a
        # parse failure, never a wrong-class error
        expect(wrong_class).to be(false)
        expect { Pubid::BsiPfs.parse(input) }
          .to raise_error(Pubid::Errors::ParseError)
      end
    end
  end

  # THE LEDGER: the measured boundary, pinned per payload file —
  # absorbed / classified (by divergence signature) / unabsorbed. A new
  # corpus row, a corpus file, or a changed divergence must enter here
  # consciously.
  BSI_PFS_LEDGER = {
    "addendum_document" => { absorbed: 21, classified: {}, unabsorbed: 1 },
    "adopted_european_norm" => { absorbed: 280, classified: {}, unabsorbed: 0 },
    "adopted_international_standard" => { absorbed: 95, classified: {}, unabsorbed: 0 },
    "aerospace_standard" => { absorbed: 0, classified: {}, unabsorbed: 373 },
    "british_standard" => { absorbed: 359, classified: {}, unabsorbed: 20 },
    "bundled_identifier" => { absorbed: 0, classified: {}, unabsorbed: 38 },
    "committee_document" => { absorbed: 0, classified: {}, unabsorbed: 6 },
    "consolidated_identifier" => { absorbed: 86,
                                   classified: { "class+to_hash+to_pubid_urn+to_mr_string" => 1 },
                                   unabsorbed: 27 },
    "detailed_specification" => { absorbed: 0, classified: {}, unabsorbed: 16 },
    "disc" => { absorbed: 0, classified: {}, unabsorbed: 9 },
    "draft_document" => { absorbed: 13, classified: {}, unabsorbed: 0 },
    "expert_commentary" => { absorbed: 0, classified: {}, unabsorbed: 25 },
    "explanatory_supplement" => { absorbed: 0, classified: {}, unabsorbed: 1 },
    "flex" => { absorbed: 30, classified: {}, unabsorbed: 0 },
    "index" => { absorbed: 13, classified: {}, unabsorbed: 0 },
    "method" => { absorbed: 0, classified: {}, unabsorbed: 14 },
    "national_annex" => { absorbed: 0, classified: {}, unabsorbed: 18 },
    "publicly_available_specification" => { absorbed: 56, classified: {}, unabsorbed: 0 },
    "published_document" => { absorbed: 74, classified: {}, unabsorbed: 3 },
    "section" => { absorbed: 0, classified: {}, unabsorbed: 11 },
    "set" => { absorbed: 0, classified: {}, unabsorbed: 1 },
    "standalone_amendment" => { absorbed: 4, classified: {}, unabsorbed: 0 },
    "supplement_document" => { absorbed: 0, classified: {}, unabsorbed: 33 },
    "supplementary_index" => { absorbed: 0, classified: {}, unabsorbed: 1 },
    "technical_specification" => { absorbed: 3, classified: {}, unabsorbed: 0 },
    "test_method" => { absorbed: 6, classified: {}, unabsorbed: 0 },
    "value_added_publication" => { absorbed: 0, classified: {}, unabsorbed: 6 },
  }.freeze

  it "the measured absorption matches the pinned ledger" do
    actual = measured.to_h do |fname, groups|
      [fname,
       { absorbed: groups[:absorbed].size,
         classified: groups[:classified].transform_values(&:size),
         unabsorbed: groups[:unabsorbed].size }]
    end
    expect(actual).to eq(BSI_PFS_LEDGER)
    # the ledger covers every payload file: a new corpus file must enter
    # the ledger consciously, like a new row
    expect(actual.keys).to match_array(BSI_PFS_LEDGER.keys)
  end

  it "absorbs 1,040 rows at byte parity with one declared classified divergence" do
    absorbed_total = measured.values.sum { |g| g[:absorbed].size }
    expect(absorbed_total).to eq(1040)
    classified_total = measured.values.sum do |g|
      g[:classified].values.map(&:size).sum
    end
    expect(classified_total).to eq(1)
  end

  it "no row raises a non-parse error anywhere (the rejection contract)" do
    wrong = measured.values.flat_map { |g| g[:unabsorbed] }
                    .select { |r| r[2].to_s.start_with?("NON-PARSE-ERROR") }
    expect(wrong).to be_empty
    expect(measured.values.sum { |g| g[:coded_error].size }).to eq(0)
  end

  # The negative corpus: every ground-truth rejection stays a rejection.
  it "rejects every _negative corpus row" do
    neg = File.join(corpus_dir, "bsi", "_negative.yaml")
    rows = Array(YAML.safe_load_file(neg)).map { |r| r["input"] }
    expect(rows.size).to eq(57)
    rows.each do |input|
      expect { Pubid::BsiPfs.parse(input) }
        .to raise_error(Pubid::Errors::ParseError), input.inspect
    end
  end

  # The composition story, on real corpus shapes: the module-composition
  # faces the flavor absorbs (parse + printed face), each one of the
  # library's composition claims exercised.
  describe "the module-composition faces" do
    it "national.prefix over the plain BS face (the module's token as data)" do
      id = Pubid::BsiPfs.parse("BS 10005:1995")
      expect(id).to be_a(Pubid::BsiPfs::Identifiers::BritishStandard)
      expect(id.to_s).to eq("BS 10005:1995")
      expect(id.to_hash).to eq(Pubid::Bsi.parse("BS 10005:1995").to_hash)
      expect(id.to_urn).to eq("urn:bsi:bs:10005:1995")
      expect(id.to_mr_string).to eq("bs.10005.1995")
    end

    it "en.overlay over the cen inner: BS EN is the CEN adoption chain" do
      id = Pubid::BsiPfs.parse("BS EN 1073-2:2002")
      expect(id).to be_a(Pubid::BsiPfs::Identifiers::AdoptedEuropeanNorm)
      expect(id.to_s).to eq("BS EN 1073-2:2002")
      # the adopted document is the wrapper's uniform `base` (the identity
      # composition the modules declare), and the wrapper's identity is
      # the ROOT document's: the coded URN, MR slug and hash slot
      expect(id.base).to be_a(Pubid::CenCenelec::Identifier)
      expect(id.to_hash).to eq(Pubid::Bsi.parse("BS EN 1073-2:2002").to_hash)
      expect(id.to_urn).to eq("urn:bsi:bs:1073:-2:2002")
      expect(id.to_mr_string).to eq("bs.1073-2.2002")
      expect(id.to_pubid_urn)
        .to eq("urn:pubid:bsi:cencenelec.en:1073:part-2:year-2002:aen")
    end

    it "the multi-level chain: BS EN ISO is a BSI wrapper over a CEN " \
       "adoption over the ISO document" do
      id = Pubid::BsiPfs.parse("BS EN ISO 105-B06:2020")
      expect(id).to be_a(Pubid::BsiPfs::Identifiers::AdoptedEuropeanNorm)
      # the BSI wrapper's uniform `base`, the CEN adoption's own
      # `adopted` slot (the CEN flavor's naming — each flavor names its
      # own wrapper slot), and the ISO document under it
      expect(id.base).to be_a(Pubid::CenCenelec::Identifier)
      expect(id.base.adopted).to be_a(Pubid::Iso::Identifier)
      expect(id.to_s).to eq("BS EN ISO 105-B06:2020")
      expect(id.to_urn).to eq("urn:bsi:bs:105:-B06:2020")
    end

    it "iso.inner and iec.inner as the adopted inners (BS ISO / BS IEC)" do
      iso = Pubid::BsiPfs.parse("BS ISO 8601:2019")
      expect(iso).to be_a(Pubid::BsiPfs::Identifiers::AdoptedInternationalStandard)
      expect(iso.base).to be_a(Pubid::Iso::Identifier)
      expect(iso.to_s).to eq("BS ISO 8601:2019")
      expect(iso.to_urn).to eq("urn:bsi:bs:8601:2019")

      iec = Pubid::BsiPfs.parse("BS IEC 60747-8:2000")
      expect(iec.base).to be_a(Pubid::Iec::Identifier)
      expect(iec.to_s).to eq("BS IEC 60747-8:2000")
    end

    it "the national head over the DD/PD designations adopting CEN documents" do
      input = "DD CEN ISO/TS 12180-1:2007"
      dd = Pubid::BsiPfs.parse(input)
      expect(dd).to be_a(Pubid::BsiPfs::Identifiers::AdoptedEuropeanNorm)
      expect(dd.base).to be_a(Pubid::CenCenelec::Identifier)
      expect(dd.to_s).to eq(input)
      # the nested publisher body form (the nested {"body" => "DD"} the
      # serialization declaration keeps) and the root-through identity
      expect(dd.to_hash).to eq(Pubid::Bsi.parse(input).to_hash)
      expect(dd.to_urn).to eq("urn:bsi:dd:12180:-1:2007")
    end

    it "the IEC-internal runs stay inside the delegated adoption" do
      frag = Pubid::BsiPfs.parse("BS EN IEC 60601-1/FRAG1")
      expect(frag.to_s).to eq("BS EN IEC 60601-1/FRAG1")
      expect(frag.base.adopted).to be_a(Pubid::Iec::Identifier)

      amd_frag = Pubid::BsiPfs.parse("BS EN IEC 61535/AMD1/FRAG1")
      expect(amd_frag.to_s).to eq("BS EN IEC 61535/AMD1/FRAG1")
    end

    it "supplements.core: the plus-separated amendment run is a " \
       "consolidated bundle over the composition" do
      plain = Pubid::BsiPfs.parse("BS 10125:2014+A1:2016")
      expect(plain).to be_a(Pubid::BsiPfs::Identifiers::ConsolidatedIdentifier)
      expect(plain.identifiers.first)
        .to be_a(Pubid::BsiPfs::Identifiers::BritishStandard)
      expect(plain.identifiers.last).to be_a(Pubid::BsiPfs::Identifiers::Amendment)
      expect(plain.to_s).to eq("BS 10125:2014+A1:2016")
      # the marker-less bundle (the coded-BSI shape): the members carry
      # the bundle's base, the URN appends the member chains directly,
      # and the MR slug is the base document's own
      expect(plain.identifiers.last.base).to eq(plain.identifiers.first)
      expect(plain.to_urn).to eq("urn:bsi:bs:10125:2014:amd:1:2016")
      expect(plain.to_mr_string).to eq("bs.10125.2014")
      expect(plain.to_pubid_urn)
        .to eq("urn:pubid:bsi:consol:ids-(bsi:bs:10125:year-2014)," \
               "(bsi:bs:10125:year-2014:amd:1:year-2016):edges-consolidates-" \
               "((bsi:bs:10125:year-2014))")

      adopted = Pubid::BsiPfs.parse("BS EN 1005-1:2001+A1:2008")
      expect(adopted).to be_a(Pubid::BsiPfs::Identifiers::ConsolidatedIdentifier)
      expect(adopted.identifiers.first)
        .to be_a(Pubid::BsiPfs::Identifiers::AdoptedEuropeanNorm)
      expect(adopted.to_s).to eq("BS EN 1005-1:2001+A1:2008")
      expect(adopted.to_urn).to eq("urn:bsi:bs:1005:-1:2001:amd:1:2008")
    end

    it "the marker-less bundle's to_hash is byte-identical with the coded " \
       "flavor's" do
      plain = Pubid::BsiPfs.parse("BS 10125:2014+A1:2016")
      expect(plain.to_hash).to eq(Pubid::Bsi.parse("BS 10125:2014+A1:2016").to_hash)
    end

    it "the typed trio carries the declared stage registry row " \
       "(type/stage/typed_stage, harmonized stages included)" do
      pas = Pubid::BsiPfs.parse("PAS 003:1994")
      expect(pas.to_hash).to eq(Pubid::Bsi.parse("PAS 003:1994").to_hash)
      expect(pas.typed_stage.code).to eq("pubpas")
      expect(pas.typed_stage.harmonized_stages).to eq(%w[60.00 60.60])
      # the coded URN's type abbr and stage segments (a stage_code String
      # is never the :published Symbol — the coded generator's own
      # comparison, reproduced byte-for-byte)
      expect(pas.to_urn).to eq("urn:bsi:bs:003:1994:pas:stage.published")
      expect(pas.to_mr_string).to eq("bs.pas.003.1994")

      pd = Pubid::BsiPfs.parse("PD 5730")
      expect(pd.to_hash).to eq(Pubid::Bsi.parse("PD 5730").to_hash)
      expect(pd.to_urn).to eq("urn:bsi:bs:5730:pd:stage.published")
      expect(pd.to_mr_string).to eq("bs.pd.5730")
    end

    it "the face-only standalone amendment composes (issue #151): the head " \
       "token prints and selects the class, nothing serializes beyond _type" do
      id = Pubid::BsiPfs.parse("AMD 11015")
      expect(id).to be_a(Pubid::BsiPfs::Identifiers::StandaloneAmendment)
      expect(id.to_s).to eq("AMD 11015")
      expect(id.to_hash).to eq(Pubid::Bsi.parse("AMD 11015").to_hash)
      expect(id.to_urn).to eq("urn:bsi:bs:11015")
      expect(id.to_pubid_urn).to eq("urn:pubid:bsi:sa:11015")
      expect(id.to_mr_string).to eq("bs.11015")
      expect(Pubid::BsiPfs::Identifier.from_hash(id.to_hash)).to eq(id)
    end

    it "the glued adopted edition face renders (BS HD IEC 60364-8-81 ED1)" do
      input = "BS HD IEC 60364-8-81 ED1"
      id = Pubid::BsiPfs.parse(input)
      expect(id.to_s).to eq(input)
      expect(id.edition).to eq("1")
      expect(id.to_hash).to eq(Pubid::Bsi.parse(input).to_hash)
      expect(id.to_urn).to eq("urn:bsi:bs:60364:-8:-81:v1")
      expect(id.to_pubid_urn)
        .to eq("urn:pubid:bsi:cencenelec.aen:pub-HD:adopted-" \
               "(iec:is:60364:part-8:subpart-81):aen:ed-1")
    end

    it "the publisher-type designation faces (PAS/PD/DD/TS) parse with the " \
       "printed face" do
      {
        "PAS 003:1994" => Pubid::BsiPfs::Identifiers::PubliclyAvailableSpecification,
        "PD 5730" => Pubid::BsiPfs::Identifiers::PublishedDocument,
        "DD 136-2:1986" => Pubid::BsiPfs::Identifiers::DraftDocument,
        "TS 1:1995" => Pubid::BsiPfs::Identifiers::TechnicalSpecification,
      }.each do |input, klass|
        id = Pubid::BsiPfs.parse(input)
        expect(id).to be_a(klass)
        expect(id.to_s).to eq(input)
        expect(id.to_hash["publisher"]).to be_nil # the designation IS the publisher
      end
    end

    it "the glued letter stays in the number and the part keeps its dash " \
       "in the URN" do
      glued = Pubid::BsiPfs.parse("BS 1000A:1961")
      expect(glued.number).to eq("1000A")
      expect(glued.to_hash).to eq(Pubid::Bsi.parse("BS 1000A:1961").to_hash)

      part = Pubid::BsiPfs.parse("BS 1016-107.2:1991")
      expect(part.part).to eq("107.2")
      expect(part.to_urn).to eq("urn:bsi:bs:1016:-107.2:1991")

      multi = Pubid::BsiPfs.parse("BS 5550-1.3.3:1980")
      expect(multi.part).to eq("1.3.3")
      expect(multi.to_urn).to eq("urn:bsi:bs:5550:-1.3.3:1980")
    end

    it "CISPR is refused (the coded flavor routes it to the aerospace " \
       "series, a family outside this surface)" do
      expect { Pubid::BsiPfs.parse("BS CISPR 12:1997") }
        .to raise_error(Pubid::Errors::ParseError)
    end

    it "carries the resolved module composition for introspection" do
      expect(Pubid::BsiPfs::MODULES.map { |m| m[:name] })
        .to eq(%w[iso.inner iec.inner en.overlay national.prefix
                  supplements.core])
      expect(Pubid::BsiPfs::MODULES.first[:identity][:composition])
        .to eq("wrapper-with-adopted")
      expect(Pubid::BsiPfs::MODULES.find { |m| m[:name] == "national.prefix" }[:version]).to eq(1)
    end
  end

  # The #190 absorbed families: each surface measured byte-identical
  # with the coded flavor on a representative corpus shape (the full
  # ledger above pins every row).
  describe "the #190 absorbed families (wrapper, select, suffix, folds)" do
    {
      "BS 1902-2.3:Addendum No. 1:1976" => Pubid::Bsi::Identifiers::AddendumDocument,
      "BS 2000-0:Addendum 1:1983" => Pubid::Bsi::Identifiers::AddendumDocument,
      "BS 449-2:1969 Addendum No. 1:1975" => Pubid::Bsi::Identifiers::AddendumDocument,
      "BSI Flex 1886 v2.0:2024-09" => Pubid::Bsi::Identifiers::Flex,
      "BS 5000:Index:1981" => Pubid::Bsi::Identifiers::Index,
      "BS 5000 Index Issue 4:1980" => Pubid::Bsi::Identifiers::Index,
      "BS 185 Index:1963" => Pubid::Bsi::Identifiers::Index,
      "BS 1006:B01C:LFS8:1987" => Pubid::Bsi::Identifiers::TestMethod,
      "BS 7671 AMD2" => Pubid::Bsi::Identifiers::ConsolidatedIdentifier,
      "BS EN 60335-2-27 AMD2" => Pubid::Bsi::Identifiers::ConsolidatedIdentifier,
      "BS EN 60335-2-53 AMD AA" => Pubid::Bsi::Identifiers::ConsolidatedIdentifier,
      "BS ISO 12640:1997 (R03)" => Pubid::Bsi::Identifiers::AdoptedInternationalStandard,
      "BS ISO/IEC 10918-1:1994 (R01)" => Pubid::Bsi::Identifiers::AdoptedInternationalStandard,
      "BS ISO IEC 80079-34:2020" => Pubid::Bsi::Identifiers::AdoptedInternationalStandard,
      "BS EN IEC IEEE 60534-1:2016" => Pubid::Bsi::Identifiers::AdoptedEuropeanNorm,
      "PD CISPR TR 16-3:2003" => Pubid::Bsi::Identifiers::AdoptedInternationalStandard,
      "PD IWA 18:2016" => Pubid::Bsi::Identifiers::AdoptedInternationalStandard,
      "BS 1428:B2:1953" => Pubid::Bsi::Identifiers::BritishStandard,
      "BS 1374/K" => Pubid::Bsi::Identifiers::BritishStandard,
      "BS 1016-107.2:1991" => Pubid::Bsi::Identifiers::BritishStandard,
      "BS 4114 CI:1967" => Pubid::Bsi::Identifiers::BritishStandard,
    }.each do |input, coded_class|
      it "#{input.inspect} agrees byte-for-byte with the coded flavor " \
         "(#{coded_class.name.split('::').last})" do
        coded = Pubid::Bsi.parse(input)
        pfs = Pubid::BsiPfs.parse(input)

        expect(coded).to be_a(coded_class)
        expect(pfs.class.name.split("::").last)
          .to eq(coded.class.name.split("::").last)
        expect(pfs.to_s).to eq(coded.to_s)
        expect(pfs.to_hash).to eq(coded.to_hash)
        expect(pfs.to_urn).to eq(coded.to_urn)
        expect(pfs.to_pubid_urn).to eq(coded.to_pubid_urn)
        expect(safe_call.call(pfs, :to_mr_string))
          .to eq(safe_call.call(coded, :to_mr_string))
        expect(Pubid::BsiPfs::Identifier.from_hash(pfs.to_hash)).to eq(pfs)
      end
    end

    it "the addendum wrapper drops the render-only 'No.' from the wire " \
       "and round-trips through the uniform base slot" do
      id = Pubid::BsiPfs.parse("BS 1902-2.3:Addendum No. 1:1976")
      expect(id).to be_a(Pubid::BsiPfs::Identifiers::AddendumDocument)
      expect(id.base).to be_a(Pubid::BsiPfs::Identifiers::BritishStandard)
      expect(id.to_hash).not_to have_key("addendum_type")
      expect(id.to_pubid_urn)
        .to eq("urn:pubid:bsi:bs:1902:part-2.3:ad:addn-1:addy-1976")
    end

    it "the Flex month pads to two digits while the wire carries the Integer" do
      id = Pubid::BsiPfs.parse("BSI Flex 1886 v2.0:2024-09")
      expect(id).to be_a(Pubid::BsiPfs::Identifiers::Flex)
      expect(id.month).to eq(9)
      expect(id.to_hash["month"]).to eq(9)
      expect(id.edition).to eq("2.0")
      expect(id.to_s).to eq("BSI Flex 1886 v2.0:2024-09")
    end

    it "the index separator stores the coded spelling facet" do
      expect(Pubid::BsiPfs.parse("BS 5000:Index:1981").to_hash["index_format"])
        .to eq("colon")
      expect(Pubid::BsiPfs.parse("BS 185 Index:1963").to_hash["index_format"])
        .to eq("space")
    end

    it "the adopted reaffirmation stays on the wrapper, not the base" do
      id = Pubid::BsiPfs.parse("BS ISO 12640:1997 (R03)")
      expect(id.reaffirmation_year).to eq("03")
      expect(id.base.reaffirmation_year).to be_nil
      expect(id.to_pubid_urn)
        .to eq("urn:pubid:bsi:iso.is:12640:year-1997:ais:reaffirm-03")
    end

    it "the AMD suffix members render inside the consolidated run" do
      id = Pubid::BsiPfs.parse("BS EN 60335-2-53 AMD AA")
      expect(id.to_s).to eq("BS EN 60335-2-53 AMD AA")
      suffix_member = id.identifiers.last
      expect(suffix_member.amd_suffix_form).to be(true)
      expect(suffix_member.number).to eq("AA")
    end
  end

  describe "the declared negatives (both flavors reject)" do
    '
      nonsense
      BS EN 1073-2:20002
    '.split("\n").map(&:strip).reject(&:empty?).each do |input|
      it "rejects #{input.inspect} with the coded flavor's ParseError" do
        expect { Pubid::Bsi.parse(input) }
          .to raise_error(Pubid::Errors::ParseError)
        expect { Pubid::BsiPfs.parse(input) }
          .to raise_error(Pubid::Errors::ParseError)
      end
    end
  end

  describe "the boundary (the coded flavor accepts them from OTHER " \
           "families; the composition refuses what its model cannot " \
           "represent)" do
    '
      EN 1325
      ISO 9001:2015
      DISC PD 0005:1995
      BS A 103:2025
      BS 1580:Parts 1 and 2:1962
      14/30300822 DC
      NA to BS EN 1996-1-2:2005
      BS 7722:2006 BOOK
      BS 31100:2021 ExComm
      BS 1425:Supplement No. 1:1966
      BS 2782-10:Method 1006:1978
      BS 1902-2.3:Addendum No.  1:1976
      BS CISPR 12:1997
      BS 2X 26:2001
      BS 1000[9]:1971
      PD 854a:1951
    '.split("\n").map(&:strip).reject(&:empty?).each do |input|
      it "parses #{input.inspect} in the coded flavor, refuses it in the " \
         "composed flavor" do
        expect { Pubid::Bsi.parse(input) }.not_to raise_error
        expect { Pubid::BsiPfs.parse(input) }
          .to raise_error(Pubid::Errors::ParseError)
      end
    end
  end
end
