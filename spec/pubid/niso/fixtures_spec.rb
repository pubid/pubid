# frozen_string_literal: true

require "spec_helper"

# Round-trip every real identifier in the NISO pass fixtures: parse each line
# and assert it renders back to the exact printed form (including both
# number-year and 2005-2006 year-number orders).
RSpec.describe "NISO Fixture Round-trip" do
  include FixtureFileHelper

  fixture_dir = File.join(__dir__, "../../fixtures/niso/identifiers/pass")

  Dir.glob(File.join(fixture_dir, "*.txt")).each do |fixture_file|
    describe File.basename(fixture_file) do
      it "parses and round-trips every identifier" do
        read_fixture_file(fixture_file).each do |ref|
          expect(Pubid::Niso.parse(ref).to_s).to eq(ref)
        end
      end
    end
  end
end
