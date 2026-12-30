# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Pubid::Iec::Parser.normalize_input" do
  subject(:parser) { Pubid::Iec::Parser }

  it "normalizes tab and comma separated editions and IEV shorthand" do
    expect(parser.normalize_input("IECEE AD-001\tED1.6"))
      .to eq("IECEE AD-001 ED1.6")
    expect(parser.normalize_input("IEC CAB-G01:2025-02, Ed. 2.1"))
      .to eq("IEC CAB-G01:2025-02 Ed. 2.1")
    expect(parser.normalize_input("IEV-351")).to eq("IEC 60050-351")
  end

  # The stages rewrite a private buffer in place; the caller's string must
  # never be touched, and a frozen input must be accepted.
  it "leaves the caller's string untouched and accepts a frozen one" do
    input = +"IEV 351\tx"
    frozen = input.dup.freeze
    expect(parser.normalize_input(frozen)).to eq("IEC 60050 351 x")
    expect(input).to eq("IEV 351\tx")
  end
end
