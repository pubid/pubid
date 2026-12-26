# frozen_string_literal: true

require "spec_helper"
require_relative "../../support/urn_round_trip"

RSpec.describe "ASD-STAN URN round-trip" do
  include_examples "flavor URN round-trip", Pubid::AsdStan, [
    "ASD-STAN prEN 4650 P3",
    "ASD-STAN prEN 6128 P3 - Corrigendum",
    "ASD-STAN EN 9100:2018",
    "ASD-STAN TR 9255 P2",
    "S1000D Issue 6.0",
    "ASD-STE100 Issue 8",
    "SM-0001 Issue C",
  ]

  it "parses the emitted URN back to the identifier" do
    [
      "ASD-STAN prEN 4650 P3",
      "ASD-STAN EN 9100:2018",
      "S1000D Issue 6.0",
    ].each do |text|
      id = Pubid::AsdStan.parse(text)
      expect(Pubid.parse_urn(id.to_urn)).to eq(id)
    end
  end
end
