# frozen_string_literal: true

RSpec.describe "NIST dotted translation tail after a bare number " \
               "(relaton-data-nist#37)" do
  def parse(str)
    Pubid::Nist::Identifier.parse(str)
  end

  def preprocessed(str)
    Pubid::Nist::Preprocessor.new(str).call.cleaned
  end

  context "with the crawler's mixed spelling or a letter-suffixed number" do
    {
      "NIST SP 1271.ukr" => ["1271", "ukr", "NIST SP 1271(ukr)"],
      "NIST SP 1299.por" => ["1299", "por", "NIST SP 1299(por)"],
      "NIST SP 1301.spa" => ["1301", "spa", "NIST SP 1301(spa)"],
      "NIST SP 1271.es" => ["1271", "spa", "NIST SP 1271(spa)"],
      "NIST IR 8374.por" => ["8374", "por", "NIST IR 8374(por)"],
      "NIST IR 8259B.spa" => ["8259B", "spa", "NIST IR 8259B(spa)"],
      "NIST.IR.8259B.spa" => ["8259B", "spa", "NIST IR 8259B(spa)"],
      "NISTIR 8259B.por" => ["8259B", "por", "NIST IR 8259B(por)"],
    }.each do |input, (number, code, human)|
      context input do
        subject(:id) { parse(input) }

        it "reads the tail as the translation, not as a part letter" do
          expect([id.number.to_s, id.translation&.code]).to eq([number, code])
        end

        it "renders the human face" do
          expect(id.to_s(format: :human)).to eq(human)
        end

        it "parses its own human face back to the same identifier" do
          expect(parse(id.to_s(format: :human))).to eq(id)
        end
      end
    end

    it "reads the mixed, MR and bracketed spellings as one identifier" do
      expect([parse("NIST SP 1271.ukr"), parse("NIST.SP.1271.ukr")])
        .to all(eq(parse("NIST SP 1271(ukr)")))
    end
  end

  context "with a marker tail, which a space would give a wrong meaning" do
    [
      "NBS CIRC 154.sup",
      "NIST SP 1262.rev",
      "NIST SP 1262.pd",
      "NIST IR 8259B.ru",
      "NIST FIPS 197.ipd",
    ].each do |input|
      it "leaves the tail of #{input} dotted" do
        expect(preprocessed(input)).to end_with(input[/\.[a-z]+\z/])
      end
    end

    it "keeps the any-tail rule of the all-dots MR form" do
      expect(preprocessed("NIST.SP.1262.spa")).to end_with("1262 spa")
    end
  end

  context "when the fix needs the grammar or the crawler " \
          "(hand-offs nist-nwirp-gcr-and-rpt-letter-number, " \
          "nist-doi-semicolon-split)" do
    [
      "NIST NWIRP GCR 1-2",
      "NIST.NWIRP.GCR.1-2",
      "NBS RPT SA150",
      "NIST TN 1731;https://purl.fdlp.gov/GPO/gpo102019",
    ].each do |input|
      it "still rejects #{input}" do
        expect { parse(input) }.to raise_error(Pubid::Errors::ParseError)
      end
    end
  end
end
