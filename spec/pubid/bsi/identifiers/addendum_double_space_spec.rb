# frozen_string_literal: true

require "spec_helper"

RSpec.describe Pubid::Bsi::Identifiers::AddendumDocument do
  [
    "BS 1902-2.3:Addendum No. 1:1976",
    "BS 449-2:1969 Addendum No. 1:1975",
    "BS 2000-0:Addendum 1:1983",
    "BS 6034:1981:Addendum No. 1:1986",
  ].each do |ref|
    it "round-trips #{ref.inspect} with one space before the number" do
      expect(described_class.parse(ref).to_s).to eq(ref)
    end
  end

  it "reads the earlier double-space render back as the same id" do
    expect(described_class.parse("BS 1902-2.3:Addendum No.  1:1976"))
      .to eq(described_class.parse("BS 1902-2.3:Addendum No. 1:1976"))
  end
end
