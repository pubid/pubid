# frozen_string_literal: true

require "spec_helper"

RSpec.describe "BSH Fixture Round-trip" do
  include FixtureFileHelper

  fixture_dir = File.join(__dir__, "../../fixtures/bsh/identifiers/pass")

  Dir.glob(File.join(fixture_dir, "*.txt")).each do |fixture_file|
    describe File.basename(fixture_file) do
      it "parses and round-trips every identifier" do
        read_fixture_file(fixture_file).each do |ref|
          expect(Pubid::Bsh.parse(ref).to_s).to eq(ref)
        end
      end
    end
  end
end
