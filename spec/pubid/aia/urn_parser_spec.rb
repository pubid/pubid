# frozen_string_literal: true

require "spec_helper"
require_relative "../../support/urn_round_trip"

RSpec.describe "AIA URN round-trip" do
  include_examples "flavor URN round-trip", Pubid::Aia, [
    "NAS 1149",
    "NAS 1149 Rev 3",
    "NAS9300-003",
    "MS 24665RevA",
    "AIA R-017",
    "SGC-1",
    "AIA/NAS 979",
  ]

  it "parses the emitted URN back to the identifier" do
    [
      "NAS 1149",
      "MS 24665RevA",
      "AIA R-017",
      "AIA/NAS 979",
    ].each do |text|
      id = Pubid::Aia.parse(text)
      expect(Pubid.parse_urn(id.to_urn)).to eq(id)
    end
  end
end
