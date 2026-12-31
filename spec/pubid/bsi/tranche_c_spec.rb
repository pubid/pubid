# frozen_string_literal: true

require "spec_helper"

# pubid#912 Tranche C — the residual catalogue spellings folded by the BSI
# pre-parse to the spelling the baked grammar reads. Each is the same
# document printed another way; the canonical rendering is the normalized
# form.
RSpec.describe "Pubid::Bsi Tranche C pre-parse folds" do
  def parse(string)
    Pubid::Bsi::Identifier.parse(string)
  end

  {
    "BS AU 50:Part 3:Section 1:1977" => "BS AU 50-3-1:1977",
    "CP 327-404/402-50 (1951)" => "CP 327-404, 402-50:1951",
    "BS ISO/IEC 29500 PARTS 1-4:2011" => "BS ISO/IEC 29500-1-4:2011",
    "BS ISO/IEC 29500 PARTS 1-4:2012" => "BS ISO/IEC 29500-1-4:2012",
    "BS ISO/IEC 9075 1-4, 9-11, 13-14:2011" => "BS ISO/IEC 9075-1-4-9-11-13-14:2011",
    "BS ISO/IEC 9075 1-4,9-11,13-14:2003" => "BS ISO/IEC 9075-1-4-9-11-13-14:2003",
    "BS ISO/IEC 9075 1-4,9-11,13-14:2010" => "BS ISO/IEC 9075-1-4-9-11-13-14:2010",
    "BS 866 (2R) parts 1 and 2:1940" => "BS 866-(2R)-1 and 2:1940",
    "BS EN 60684-3-116 and 117:2003" => "BS EN 60684-3-116 to 117:2003",
    "BS EN 60684-3-123 and 124:1995" => "BS EN 60684-3-123 to 124:1995",
    "BS EN 100114-1/Issue 1:1994" => "BS EN 100114-1/1:1994",
    "BS EN 100114-1/Issue 2:1994" => "BS EN 100114-1/2:1994",
    "BS EN 17988:2024 Series Part 1-6" => "BS EN 17988-1 to 6:2024",
    "PAS 1192-2 Corr 1 (03/13)" => "PAS 1192-2:2013+C1:2013",
  }.each do |input, rendered|
    it "parses #{input.inspect} to #{rendered.inspect}" do
      expect(parse(input).to_s).to eq(rendered)
    end

    it "re-parses the canonical #{rendered.inspect} to the same hash" do
      id = parse(input)
      expect(parse(rendered).to_hash).to eq(id.to_hash)
    end
  end
end
