# frozen_string_literal: true

require "spec_helper"
require_relative "../../support/urn_round_trip"

RSpec.describe "NEMA URN round-trip" do
  include_examples "flavor URN round-trip", Pubid::Nema, [
    "NEMA MG 10070-2026",
    "ANSI/NEMA MW 01000-2025",
    "ANSI/NEMA C78.377-2017 (R2024)",
    "ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020)",
    "NEMA 250-2014",
  ]

  it "parses the emitted URN back to the identifier" do
    [
      "NEMA MG 10070-2026",
      "ANSI/NEMA C78.377-2017 (R2024)",
      "ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020)",
    ].each do |text|
      id = Pubid::Nema.parse(text)
      expect(Pubid.parse_urn(id.to_urn)).to eq(id)
    end
  end
end
