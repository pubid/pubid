# frozen_string_literal: true

require "spec_helper"

RSpec.describe "CIE partial reference parsing" do
  # Bare references that omit the trailing year. relaton needs these to parse
  # (with year left nil) so it can match catalogue rows by excluding the year.
  partial_refs = %w[CIE\ 015 CIE\ 198].map { |s| s.tr("\\", "") }

  partial_refs.each do |ref|
    describe ref.inspect do
      subject(:id) { Pubid::Cie.parse(ref) }

      it "parses with year left nil" do
        expect(id.year).to be_nil
      end

      it "routes to the Standard identifier" do
        expect(id).to be_a(Pubid::Cie::Identifiers::Standard)
      end

      it "round-trips through to_s" do
        expect(id.to_s).to eq(ref)
      end

      it "round-trips through to_hash/from_hash" do
        hash = id.to_hash
        expect(Pubid::Cie::Identifier.from_hash(hash).to_hash).to eq(hash)
      end
    end
  end

  describe "#matches? with the omitted year ignored" do
    let(:partial) { Pubid::Cie.parse("CIE 015") }
    let(:full)    { Pubid::Cie.parse("CIE 015:2018") }
    let(:other)   { Pubid::Cie.parse("CIE 198:2011") }

    it "matches a full id of the same document when ignoring the year" do
      expect(partial.matches?(full, ignore: [:year])).to be true
    end

    it "does not match a different document" do
      expect(partial.matches?(other, ignore: [:year])).to be false
    end
  end

  describe "full ids are unaffected (routing regressions)" do
    it "still routes CIE 015:2018 to Standard with its year" do
      id = Pubid::Cie.parse("CIE 015:2018")
      expect(id).to be_a(Pubid::Cie::Identifiers::Standard)
      expect(id.year).to eq("2018")
    end

    it "still routes a bundle ref to Bundle" do
      id = Pubid::Cie.parse("CIE 198-SP1.1:2011,198-SP1.2:2011")
      expect(id).to be_a(Pubid::Cie::Identifiers::Bundle)
    end
  end

  # The year-excluded renders the relaton corpus fuzz produces over the
  # published index. Each must re-parse and render byte-identically, or the
  # fuzz records it as a known failure and the nightly corpus workflow fails.
  describe "corpus fuzz omission products" do
    fuzz_products = {
      "CIE S 011/E" => [Pubid::Cie::Identifiers::Standard, :year],
      "CIE S 014-4/E" => [Pubid::Cie::Identifiers::Standard, :year],
      "CIE S 019/E" => [Pubid::Cie::Identifiers::Standard, :year],
      "CIE x026" => [Pubid::Cie::Identifiers::Conference, :year],
      "CIE x032" => [Pubid::Cie::Identifiers::Conference, :year],
      "CIE x039" => [Pubid::Cie::Identifiers::Conference, :year],
      "CIE x051/4co9x8" => [Pubid::Cie::Identifiers::Conference, :year],
      "CIE IEC 017-1987" => [Pubid::Cie::Identifiers::JointPublished, :part],
      "CIE IEC 017.4" => [Pubid::Cie::Identifiers::JointPublished, :year],
    }

    fuzz_products.each do |ref, (klass, omitted)|
      describe ref.inspect do
        subject(:id) { Pubid::Cie.parse(ref) }

        it "parses to the expected identifier" do
          expect(id).to be_a(klass)
        end

        it "leaves the omitted component nil" do
          expect(id.exclude(omitted).to_s).to eq(id.to_s)
        end

        it "round-trips through to_s" do
          expect(id.to_s).to eq(ref)
        end

        it "round-trips through to_hash/from_hash" do
          hash = id.to_hash
          expect(Pubid::Cie::Identifier.from_hash(hash).to_hash).to eq(hash)
        end
      end
    end

    dated_forms = %w[CIE\ S\ 011/E:2003 CIE\ S\ 014-4/E:2007 CIE\ x026:2005
                     CIE\ x039:2014].map { |s| s.tr("\\", "") }
    it "re-parses the year exclusion of every dated /E: and x: print" do
      dated_forms.each do |dated|
        excluded = Pubid::Cie.parse(dated).exclude(:year)
        expect(Pubid::Cie.parse(excluded.to_s).to_s)
          .to eq(excluded.to_s), "the year-excluded render of #{dated.inspect} " \
                                 "is #{excluded.to_s.inspect}"
      end
    end

    it "keeps the dated attested shapes unchanged" do
      expect(Pubid::Cie.parse("CIE S 011/E:2003").to_s).to eq("CIE S 011/E:2003")
      expect(Pubid::Cie.parse("CIE IEC 017.4-1987").to_s).to eq("CIE IEC 017.4-1987")
    end
  end
end
