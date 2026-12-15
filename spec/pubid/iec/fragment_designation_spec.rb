# frozen_string_literal: true

# The letter-coded fragment designations of the IEC Webstore.
#
# A fragment's designation is not always a number. IEC prints a bare
# letter code for the database-fragment runs of IEC 60417/60617 and the
# 61158 fieldbus service elements ("/FRAGF", "/FRAGf", "/FRAGX",
# "/FRAGE", "/FRAGold") and a letter plus an index on the indexed faces
# ("/FRAGI10" is an interpretation-sheet fragment, "/FRAGf1",
# "/FRAGF2"). The flywheel's first IEC harvest attested 1286 such
# spellings — 95% of the grammar-gap bucket of pubid/pubid-testsuite#134
# — so the grammar grew the designations (pubid/pubid-grammar#175).
#
# The designation rides the SAME model slot the numbered face uses
# (FragmentIdentifier#fragment_number, a string), so neither the builder
# nor the renderer changed: `render_fragment` prints the slot after
# "FRAG", the render is a fixed point, and the stored hash shape is the
# numbered face's.
RSpec.describe "IEC letter-coded fragment designations" do
  describe "the bare letter codes" do
    rows = {
      "IEC 61158-5-11/FRAGF ED1" => "F",
      "IEC 60079-10-1/FRAGf ED2" => "f",
      "IEC 61196-1-110/FRAGX ED1" => "X",
      "IEC 61076-7/FRAGE ED1" => "E",
      "IEC 62282-6-101/FRAGold ED1" => "old",
    }.freeze

    rows.each do |input, designation|
      context input do
        let(:id) { Pubid::Iec.parse(input) }

        it "builds a base-carrying published fragment" do
          expect(id).to be_a(Pubid::Iec::Identifiers::FragmentIdentifier)
          expect(id.base).to be_a(Pubid::Iec::Identifiers::InternationalStandard)
          expect(id.typed_stage.stage_code.to_s).to eq("published")
        end

        it "keeps the letter code in the designation slot" do
          expect(id.fragment_number).to eq(designation)
        end

        it "renders the input back byte-identically" do
          expect(id.to_s).to eq(input)
        end

        it "re-parses its own render to the same identifier" do
          expect(Pubid::Iec.parse(id.to_s)).to eq(id)
        end

        it "is == its from_hash(to_hash) round trip" do
          expect(Pubid::Iec::Identifier.from_hash(id.to_hash)).to eq(id)
        end
      end
    end
  end

  describe "the indexed designations (letter plus number)" do
    rows = {
      "IEC 60598-1/FRAGI10 ED5" => "I10",
      "IEC 61643-312/FRAGf1 ED1" => "f1",
      "IEC 60417-C00-398/FRAGF2 ED1" => "F2",
    }.freeze

    rows.each do |input, designation|
      context input do
        let(:id) { Pubid::Iec.parse(input) }

        it "keeps the whole designation, letter and index" do
          expect(id.fragment_number).to eq(designation)
        end

        it "renders the input back byte-identically" do
          expect(id.to_s).to eq(input)
        end

        it "re-parses its own render to the same identifier" do
          expect(Pubid::Iec.parse(id.to_s)).to eq(id)
        end
      end
    end
  end

  describe "the carriers a fragment layer rides" do
    # The designation is the fragment layer's, so every carrier the
    # numbered face rides carries the letter code too.
    context "a typed base (PAS)" do
      let(:id) { Pubid::Iec.parse("IEC PAS 62746-10-1/FRAGF ED1") }

      it "builds the fragment over the PAS base" do
        expect(id).to be_a(Pubid::Iec::Identifiers::FragmentIdentifier)
        expect(id.base).to be_a(Pubid::Iec::Identifiers::PubliclyAvailableSpecification)
        expect(id.fragment_number).to eq("F")
        expect(id.to_s).to eq("IEC PAS 62746-10-1/FRAGF ED1")
      end
    end

    context "a copublished base" do
      let(:id) { Pubid::Iec.parse("IEC/ASTM 62885-7/FRAGF ED1") }

      it "keeps the copublisher and the designation" do
        expect(id.base.copublishers.map(&:to_s)).to eq(["ASTM"])
        expect(id.fragment_number).to eq("F")
        expect(id.to_s).to eq("IEC/ASTM 62885-7/FRAGF ED1")
      end
    end

    context "an interpretation sheet over the fragment" do
      # "IEC 60079-1/FRAGF/ISH1 ED7": the sheet layer wraps the fragment.
      let(:id) { Pubid::Iec.parse("IEC 60079-1/FRAGF/ISH1 ED7") }

      it "wraps the letter-coded fragment in the sheet" do
        expect(id).to be_a(Pubid::Iec::Identifiers::InterpretationSheet)
        expect(id.base).to be_a(Pubid::Iec::Identifiers::FragmentIdentifier)
        expect(id.base.fragment_number).to eq("F")
      end

      it "renders the input back byte-identically" do
        expect(id.to_s).to eq("IEC 60079-1/FRAGF/ISH1 ED7")
      end

      it "is == its from_hash(to_hash) round trip" do
        expect(Pubid::Iec::Identifier.from_hash(id.to_hash)).to eq(id)
      end
    end
  end

  describe "a fragment of a TYPED document is still a FRAG" do
    # The fragment's typed stage comes from the token that carries the FRAG
    # layer, never from the base's type. Reading the base's token built a
    # fragment whose typed_stage was the base's ("Technical Report" for a
    # fragment of a TR), so the parsed object was not == its own
    # from_hash(to_hash) twin — the round-trip gate over the pass fixtures
    # (root_number_spec.rb) is what caught it. Both faces are covered: the
    # defect predates the letter codes and affected the numbered face too.
    {
      "IEC TR 60825-5/FRAGf ED2" => "TechnicalReport",
      "IEC TR 60825-5/FRAG1 ED2" => "TechnicalReport",
      "IEC TS 60034-32/FRAGF ED1" => "TechnicalSpecification",
      "IEC TS 60034-32/FRAG1 ED1" => "TechnicalSpecification",
      "IEC PAS 62746-10-1/FRAGF ED1" => "PubliclyAvailableSpecification",
      "CISPR PAS 39/FRAGF ED1" => "PubliclyAvailableSpecification",
    }.each do |input, base_klass|
      context input do
        let(:id) { Pubid::Iec.parse(input) }

        it "keeps the base's type on the base" do
          expect(id.base.class.name)
            .to eq("Pubid::Iec::Identifiers::#{base_klass}")
        end

        it "carries the fragment's own published FRAG stage" do
          expect(id.typed_stage.code.to_s).to eq("frag")
          expect(id.typed_stage.stage_code.to_s).to eq("published")
        end

        it "is == its from_hash(to_hash) round trip" do
          expect(Pubid::Iec::Identifier.from_hash(id.to_hash)).to eq(id)
        end

        it "renders the input back byte-identically" do
          expect(id.to_s).to eq(input)
        end
      end
    end
  end

  describe "the letter code is the FRAG layer's alone" do
    # supplement_second_part stays closed for every other supplement type:
    # a letter is a fragment designation, never an amendment's number.
    ["IEC 61158-5-11/AMDf ED1", "IEC 61158-5-11/CORold ED1"].each do |input|
      it "rejects #{input.inspect}" do
        expect { Pubid::Iec.parse(input) }
          .to raise_error(Pubid::Errors::ParseError)
      end
    end
  end

  describe "the corrigendum-fragment face is not a letter code" do
    # ".../COR1/FRAGC1 ED1" is a tracked-debt spelling (the pubid#731
    # hand-off). The grammar's "C" + digits predicate still keeps it out of
    # the LETTER-CODE rules — it is not a FRAG fragment designated "C1" —
    # but the widened grammar (pubid-grammar#187) now reads the face itself
    # through its FRAGC typed-stage token, as it always read the
    # edition-less twin.
    it "parses the debt spelling as a corrigendum fragment" do
      id = Pubid::Iec.parse("IEC 60050-802/COR1/FRAGC1 ED1")
      expect(id).to be_a(Pubid::Iec::Identifiers::FragmentIdentifier)
      # the letter-code route did not claim "C1": the designation is the
      # numbered "1" behind the FRAGC notation, and the base is the COR1.
      expect(id.fragment_number).to eq("1")
      expect(id.base).to be_a(Pubid::Iec::Identifiers::Corrigendum)
      expect(id.base.number).to eq("1")
      expect(id.to_s).to eq("IEC 60050-802/COR1/FRAGC1 ED1")
    end

    it "still parses the corrigendum-fragment face without an edition" do
      id = Pubid::Iec.parse("IEC 60050-191/COR1/FRAGC1")
      expect(id).to be_a(Pubid::Iec::Identifiers::FragmentIdentifier)
      expect(id.to_s).to eq("IEC 60050-191/COR1/FRAGC1")
    end
  end

  describe "the numbered face is untouched" do
    # The new grammar rules match only the letter-coded spellings; the
    # numbered face keeps the generic supplement route it always parsed
    # through. The full attested map lives in fragment_ladder_spec.rb.
    let(:id) { Pubid::Iec.parse("IEC 60050-191/FRAG1 ED2") }

    it "keeps the numbered designation" do
      expect(id.fragment_number).to eq("1")
      expect(id.to_s).to eq("IEC 60050-191/FRAG1 ED2")
    end
  end

  describe "the official URN carries no fragment atom (pre-existing)" do
    # The URN schemes of the fleet print no fragment designation — not the
    # numbered face's, not the letter code's (pubid_urn_schema declares the
    # "frag" atom, the generator emits no fragment layer). Pinned here so
    # the gap is visible per face; changing it is a URN-wave decision, not
    # a parse-round one.
    it "emits the same URN for the numbered and the letter-coded face" do
      numbered = Pubid::Iec.parse("IEC 60050-191/FRAG1 ED2")
      coded = Pubid::Iec.parse("IEC 61158-5-11/FRAGF ED1")
      expect(numbered.to_urn).to eq("urn:iec:std:iec:60050-191:::ed-2:")
      expect(coded.to_urn).to eq("urn:iec:std:iec:61158-5-11:::ed-1:")
    end
  end
end
