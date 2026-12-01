# frozen_string_literal: true

RSpec.describe "IEEE registered mark in the input" do
  def parse(string)
    Pubid::Ieee::Identifier.parse(string)
  end

  it "parses a number that carries the registered mark" do
    expect(parse("IEEE Std 1003.1®-2017").to_s).to eq("IEEE Std 1003.1-2017")
  end

  it "parses to the same identifier as the unmarked spelling" do
    expect(parse("IEEE Std 1003.1®-2017"))
      .to eq(parse("IEEE Std 1003.1-2017"))
  end

  it "derives the rendered mark from the number, not from the input" do
    expect(parse("IEEE Std 1003.1®-2017").to_s(trademark: true))
      .to eq("IEEE Std 1003.1™-2017")
  end

  it "round-trips a registered series with the trademark flag" do
    expect(parse("IEEE Std 802.3®-2018").to_s(trademark: true))
      .to eq("IEEE Std 802.3®-2018")
  end

  it "strips the mark on the AIEE route" do
    expect(parse("AIEE No 13®-1930")).to eq(parse("AIEE No 13-1930"))
  end

  it "reads NESC® as the unregistered NESC spelling, not as NESC(R)" do
    expect(parse("2017 NESC® Handbook, Premier Edition"))
      .to eq(parse("2017 NESC Handbook, Premier Edition"))
  end

  it "leaves the (R) spelling alone" do
    expect(parse("2017 NESC(R) Handbook, Premier Edition").to_s)
      .to eq("IEEE Std 2017 NESC(R) Handbook, Premier Edition")
  end
end
