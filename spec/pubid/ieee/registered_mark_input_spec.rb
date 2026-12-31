# frozen_string_literal: true

RSpec.describe "IEEE trademark mark in the input" do
  def parse(string)
    Pubid::Ieee::Identifier.parse(string)
  end

  it "round-trips a marked number and derives the symbol from the fixed list" do
    id = parse("IEEE Std 1003.1®-2017")
    expect(id.trademark).to be(true)
    expect(id.to_s).to eq("IEEE Std 1003.1™-2017")
  end

  it "keeps the registered-series symbol" do
    expect(parse("IEEE Std 802.3®-2018").to_s).to eq("IEEE Std 802.3®-2018")
  end

  it "keeps an unmarked identifier unmarked (trademark: true forces it)" do
    id = parse("IEEE Std 802.3-2018")
    expect(id.trademark).to be(false)
    expect(id.to_s).to eq("IEEE Std 802.3-2018")
    expect(id.to_s(trademark: true)).to eq("IEEE Std 802.3®-2018")
  end

  it "treats marked and unmarked spellings as one document (spelling facet)" do
    marked = parse("IEEE Std 1003.1®-2017")
    plain = parse("IEEE Std 1003.1-2017")
    expect(marked).to eq(plain)
    expect(marked.hash).to eq(plain.hash)
    expect(marked.to_hash).to include("trademark" => true)
    expect(plain.to_hash).not_to have_key("trademark")
  end

  it "round-trips the mark through to_hash and from_hash" do
    id = parse("IEEE Std 802.3®-2018")
    back = Pubid::Ieee::Identifier.from_hash(id.to_hash)
    expect(back.to_s).to eq("IEEE Std 802.3®-2018")
  end

  it "round-trips the mark in a supplement, joint and copublished number" do
    expect(parse("IEEE Std 1619™-2007/Amd 1-2010").to_s)
      .to eq("IEEE Std 1619™-2007/Amd 1-2010")
    expect(parse("IEEE Std 802.16®-2004/Cor. 1-2005").to_s)
      .to eq("IEEE Std 802.16®-2004/Cor. 1-2005")
    expect(parse("ISO/IEC/IEEE P26511™/D8-2018").to_s)
      .to eq("ISO/IEC/IEEE P26511™/D8-2018")
    expect(parse("IEC/IEEE 60079-30-1™:2025").to_s)
      .to eq("IEC/IEEE 60079-30-1™:2025")
  end

  it "parses the mark on the AIEE, IRE and NESC routes" do
    expect(parse("AIEE No 13™-1930").to_s).to eq("AIEE No 13™-1930")
    expect(parse("52 IRE 7.S2™").to_s).to eq("52 IRE 7.S2™")
    expect(parse("C2™-2012 National Electrical Safety Code").to_s)
      .to eq("C2™-2012 National Electrical Safety Code")
    expect(parse("2017 NESC Handbook, Premier Edition™").to_s)
      .to eq("IEEE Std 2017 NESC Handbook, Premier Edition™")
  end

  it "leaves the (R) spelling alone" do
    expect(parse("2017 NESC(R) Handbook, Premier Edition").to_s)
      .to eq("IEEE Std 2017 NESC(R) Handbook, Premier Edition")
  end
end
