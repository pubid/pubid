# frozen_string_literal: true

require "spec_helper"

module IeeePassFixtureRenderSpec
  PASS_DIR = File.expand_path("../../fixtures/ieee/identifiers/pass", __dir__)
  PASS_FILES = Dir[File.join(PASS_DIR, "*.txt")].freeze
end

RSpec.describe "IEEE pass fixtures" do
  include FixtureFileHelper

  def recorded_renders(file)
    read_fixture_file(file).map do |line|
      match = line.match(/\A!(.+)!([^!]+)\z/)
      match ? match.captures : [line, line]
    end
  end

  it "finds the fixture files" do
    expect(IeeePassFixtureRenderSpec::PASS_FILES).not_to be_empty
  end

  IeeePassFixtureRenderSpec::PASS_FILES.each do |file|
    it "renders every entry of pass/#{File.basename(file)} as recorded" do
      mismatches = recorded_renders(file).filter_map do |input, rendered|
        actual = Pubid::Ieee.parse(input).to_s
        [input, rendered, actual] unless actual == rendered
      end
      expect(mismatches).to eq([])
    end
  end
end
