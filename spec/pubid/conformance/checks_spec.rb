# frozen_string_literal: true

require "spec_helper"

# The corpus records a multi-round normalization chain on an alias as
# `rounds` (schema: present only when > 1): the spelling reaches the
# canonical human after that many parse/render rounds, not one.
RSpec.describe Pubid::Conformance::Checks do
  def case_from(human, aliases)
    identifier = Pubid::Asme.parse(human)
    Pubid::Conformance::Corpus::Case.from_hash(
      {
        "id" => "asme.standard.example",
        "identifier" => Pubid::Conformance.plainify(identifier.to_hash),
        "representations" => {
          "human" => human,
          "urn" => identifier.to_urn,
        },
        "non_normalized_aliases" => aliases,
      },
    )
  end

  describe "an alias with a recorded rounds chain" do
    it "walks the recorded rounds instead of one" do
      test_case = case_from(
        "ASME NC-2021 (CODE CASES) Supp1",
        [{ "spelling" => "ASME NC (Code Cases)-2021 Supp1",
           "style" => "v3", "rounds" => 2 }],
      )
      expect(described_class.check_case(test_case, Pubid::Asme)).to be_empty
    end

    it "still fails a spelling that does not reach the human" do
      test_case = case_from(
        "ASME NC-2021 (CODE CASES) Supp1",
        [{ "spelling" => "ASME NC (Code Cases)-2021 Supp9",
           "style" => "v3", "rounds" => 2 }],
      )
      expect(described_class.check_case(test_case, Pubid::Asme))
        .to include("asme.standard.example alias " \
                    "ASME NC (Code Cases)-2021 Supp9")
    end
  end
end
