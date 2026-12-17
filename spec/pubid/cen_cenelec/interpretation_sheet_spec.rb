# frozen_string_literal: true

require "spec_helper"

RSpec.describe "CENELEC interpretation sheet (pubid#865)" do
  let(:parse) { ->(s) { Pubid::CenCenelec.parse(s) } }

  it "parses the printed reference number CLC/TS 50131-2-8:2012/IS1:2014" do
    id = parse.call("CLC/TS 50131-2-8:2012/IS1:2014")

    expect(id).to be_a(Pubid::CenCenelec::Identifiers::TechnicalSpecification)
    expect(id.publisher.to_s).to eq("CLC")
    expect(id.number).to eq("50131")
    expect(id.part).to eq("2-8")
    expect(id.year).to eq("2012")
    expect(id.interpretation_sheet).to eq("1")
    expect(id.interpretation_sheet_year).to eq("2014")
    expect(id.to_s).to eq("CLC/TS 50131-2-8:2012/IS1:2014")
  end

  it "parses the space spelling and keeps it on render" do
    id = parse.call("CLC/TS 50131-2-8:2012 IS1:2014")

    expect(id.interpretation_sheet).to eq("1")
    expect(id.interpretation_sheet_year).to eq("2014")
    expect(id.interpretation_sheet_separator).to eq(" ")
    expect(id.to_s).to eq("CLC/TS 50131-2-8:2012 IS1:2014")
  end

  it "parses the hyphen year spelling and keeps it on render" do
    id = parse.call("CLC/TS 50131-2-8:2012 IS1-2014")

    expect(id.interpretation_sheet).to eq("1")
    expect(id.interpretation_sheet_year).to eq("2014")
    expect(id.interpretation_sheet_year_separator).to eq("-")
    expect(id.to_s).to eq("CLC/TS 50131-2-8:2012 IS1-2014")
  end

  it "treats the separators as spelling only" do
    slash = parse.call("CLC/TS 50131-2-8:2012/IS1:2014")
    space = parse.call("CLC/TS 50131-2-8:2012 IS1:2014")
    hyphen = parse.call("CLC/TS 50131-2-8:2012 IS1-2014")

    expect(slash).to eq(space)
    expect(slash).to eq(hyphen)
    expect(slash.hash).to eq(space.hash)
  end

  it "renders the to_urn with the IS face" do
    id = parse.call("CLC/TS 50131-2-8:2012/IS1:2014")

    expect(id.to_urn)
      .to eq("urn:cen:clc:50131-2-8:2012:is:1:2014")
  end

  it "round-trips the pubid-scheme URN" do
    id = parse.call("CLC/TS 50131-2-8:2012/IS1:2014")
    urn = id.to_pubid_urn

    expect(urn)
      .to eq("urn:pubid:cencenelec:ts:50131:pub-CLC:part-2-8:year-2012:" \
             "is-1:isyear-2014")
    expect(Pubid.parse_urn(urn).to_hash).to eq(id.to_hash)
    expect(Pubid.parse_urn(urn)).to eq(id)
  end

  it "round-trips the hash" do
    id = parse.call("CLC/TS 50131-2-8:2012 IS1-2014")
    back = Pubid.from_hash(id.to_hash)

    expect(back).to eq(id)
    expect(back.to_s).to eq(id.to_s)
  end

  it "round-trips through Pubid.parse" do
    expect(Pubid.parse("CLC/TS 50131-2-8:2012 IS1:2014"))
      .to be_a(Pubid::CenCenelec::Identifiers::TechnicalSpecification)
    expect(Pubid.parse("CLC/TS 50131-2-8:2012 IS1:2014").to_s)
      .to eq("CLC/TS 50131-2-8:2012 IS1:2014")
  end

  it "keeps the EVS IS supplement model" do
    id = Pubid::Evs.parse("EVS-EN 50131-1:2006/IS1:2009")

    expect(id.supplements.length).to eq(1)
    expect(id.supplements.first.kind).to eq("IS")
    expect(id.to_s).to eq("EVS-EN 50131-1:2006/IS1:2009")
  end
end
