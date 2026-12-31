# frozen_string_literal: true

require "spec_helper"

# lutaml 0.12.17 introduced delta tracking: rendering arms the reachable
# model graph and writes parent links onto every nested model. A shared
# frozen nested model therefore raised FrozenError from to_hash. The BSI
# and CEN/CENELEC default typed stages are built fresh per fallback so no
# identifier embeds a frozen nested model.
RSpec.describe "default typed stages under lutaml delta tracking" do
  it "gives each BSI fallback identifier its own unfrozen typed stage" do
    # An unknown type token takes the builder's fallback branch
    # (DEFAULT_TYPED_STAGE). EP no longer exercises that branch: it resolves
    # to the ElectronicBook registry entry (pubid#912 Tranche B).
    builder = Pubid::Bsi::Builder.new
    first = builder.build({ type: "ZZ", number: "210" })
    second = builder.build({ type: "ZZ", number: "526" })

    expect(first.typed_stage).not_to be_frozen
    expect(second.typed_stage).not_to be_frozen
    expect(first.typed_stage).not_to be(second.typed_stage)
    expect(first.typed_stage).to eq(Pubid::Bsi::Builder::DEFAULT_TYPED_STAGE)
    expect { first.to_hash }.not_to raise_error
    expect(first.to_hash["typed_stage"])
      .to include("name" => "British Standard")
  end

  it "builds a fresh CEN/CENELEC default typed stage per call" do
    first = Pubid::CenCenelec.default_typed_stage
    second = Pubid::CenCenelec.default_typed_stage

    expect(first).not_to be_frozen
    expect(first).not_to be(second)
    expect(first).to eq(Pubid::CenCenelec::DEFAULT_TYPED_STAGE)
  end

  it "keeps the frozen constants available for comparison" do
    expect(Pubid::Bsi::Builder::DEFAULT_TYPED_STAGE).to be_frozen
    expect(Pubid::CenCenelec::DEFAULT_TYPED_STAGE).to be_frozen
  end
end
