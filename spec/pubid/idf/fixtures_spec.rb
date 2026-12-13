# frozen_string_literal: true

require "spec_helper"

# The generated IDF fixtures (spec/fixtures/idf/identifiers/{pass,fail}),
# rebuilt from identifiers/full/*.txt by `rake "validation:classify[idf]"`.
# The fail set is the flavor's rejection net (pubid#827): before it the
# fixture set held 0 fail rows, so nothing pinned what the grammar refuses.
RSpec.describe "IDF fixtures" do
  extend FixtureFileHelper
  include FixtureFileHelper

  root = File.expand_path("../../fixtures/idf/identifiers", __dir__)
  pass_files = Dir[File.join(root, "pass", "*.txt")].sort
  fail_files = Dir[File.join(root, "fail", "*.txt")].sort
  full_files = Dir[File.join(root, "full", "*.txt")].sort

  it "finds the fixture files" do
    expect(pass_files).not_to be_empty
    expect(fail_files).not_to be_empty
    expect(full_files).not_to be_empty
  end

  pass_files.each do |file|
    it "parses and renders every entry of pass/#{File.basename(file)}" do
      failures = read_pass_fixture_entries(file).reject do |input, rendered|
        Pubid::Idf.parse(input).to_s == rendered
      end
      expect(failures).to eq([])
    end
  end

  fail_files.each do |file|
    it "rejects every entry of fail/#{File.basename(file)}" do
      parsed = read_fail_fixture_inputs(file).select do |input|
        Pubid::Idf.parse(input)
      rescue Pubid::Errors::ParseError
        false
      end
      expect(parsed).to eq([])
    end
  end

  it "conserves the full/ inputs across pass/ and fail/" do
    # The full/ files carry plain inputs and legacy `!input!rendered` rows
    # alike, and one input can sit in two of them under either shape; the
    # classifier dedupes raw lines, so both sides are the distinct inputs.
    full = full_files.flat_map do |file|
      read_pass_fixture_entries(file).map(&:first)
    end.uniq
    classified = pass_files.flat_map do |file|
      read_pass_fixture_entries(file).map(&:first)
    end +
      fail_files.flat_map { |file| read_fail_fixture_inputs(file) }
    expect(classified.uniq.sort).to eq(full.sort)
  end
end
