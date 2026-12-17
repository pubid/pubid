# frozen_string_literal: true

require "spec_helper"

RSpec.describe "CENELEC FprAB draft-amendment suffix (pubid#866)" do
  let(:parse) { ->(s) { Pubid::CenCenelec.parse(s) } }

  it "parses the printed reference number EN 55013:2013/FprAB:2015" do
    id = parse.call("EN 55013:2013/FprAB:2015")

    expect(id).to be_a(Pubid::CenCenelec::Identifiers::EuropeanNorm)
    expect(id.number).to eq("55013")
    expect(id.year).to eq("2013")
    expect(id.draft_amendment_stage).to eq("Fpr")
    expect(id.draft_amendment_number).to eq("AB")
    expect(id.draft_amendment_year).to eq("2015")
    expect(id.to_s).to eq("EN 55013:2013/FprAB:2015")
  end

  it "parses the space spelling EN 55013:2013 FprAB" do
    id = parse.call("EN 55013:2013 FprAB")

    expect(id.draft_amendment_stage).to eq("Fpr")
    expect(id.draft_amendment_number).to eq("AB")
    expect(id.draft_amendment_year).to be_nil
    expect(id.draft_amendment_separator).to eq(" ")
    expect(id.to_s).to eq("EN 55013:2013 FprAB")
  end

  it "parses the numbered draft forms and the pr stage" do
    expect(parse.call("EN 285:2015/FprA1").to_s).to eq("EN 285:2015/FprA1")
    expect(parse.call("EN 285:2015/FprA1").draft_amendment_number).to eq("A1")
    expect(parse.call("EN 285:2015/prA2").draft_amendment_stage).to eq("pr")
  end

  it "treats the print separator as spelling only" do
    slash = parse.call("EN 55013:2013/FprAB:2015")
    space = parse.call("EN 55013:2013 FprAB:2015")

    expect(slash).to eq(space)
    expect(slash.hash).to eq(space.hash)
  end

  it "renders the to_urn with the amendment and stage face" do
    id = parse.call("EN 55013:2013/FprAB:2015")

    expect(id.to_urn)
      .to eq("urn:cen:en:55013:2013:amd:AB:2015:stage.final_proposal")
  end

  it "round-trips the pubid-scheme URN" do
    id = parse.call("EN 55013:2013/FprAB:2015")
    urn = id.to_pubid_urn

    expect(urn)
      .to eq("urn:pubid:cencenelec:en:55013:year-2013:damdstage-Fpr:" \
             "damdnum-AB:damdyear-2015")
    expect(Pubid.parse_urn(urn).to_hash).to eq(id.to_hash)
    expect(Pubid.parse_urn(urn)).to eq(id)
  end

  it "round-trips the hash" do
    id = parse.call("EN 55013:2013 FprAB")
    back = Pubid.from_hash(id.to_hash)

    expect(back).to eq(id)
    expect(back.to_s).to eq(id.to_s)
  end

  it "round-trips through Pubid.parse" do
    expect(Pubid.parse("EN 55013:2013 FprAB").to_s)
      .to eq("EN 55013:2013 FprAB")
  end
end
