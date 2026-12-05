# frozen_string_literal: true

require "spec_helper"

module EvsFixturesSpec
  # spec/pubid/evs/ is two levels below spec/fixtures/. A wrong glob
  # reports 0 examples instead of a failure (the EVS glob pointed at a
  # directory that does not exist and ran nothing), so the tripwire example
  # below asserts the glob is non-empty.
  PASS_FILES = Dir.glob(
    File.join(__dir__, "../../fixtures/evs/identifiers/pass", "*.txt"),
  ).freeze
end

RSpec.describe "EVS Fixture Round-trip Tests" do
  include FixtureFileHelper

  it "finds the fixture files" do
    expect(EvsFixturesSpec::PASS_FILES).not_to be_empty
  end

  describe "all fixture files" do
    EvsFixturesSpec::PASS_FILES.each do |fixture_file|
      describe File.basename(fixture_file) do
        # [input, expected rendering]: a plain row renders byte-identically,
        # a "!input!rendered" row records a normalizing parse.
        let(:entries) { read_pass_fixture_entries(fixture_file) }

        it "parses and renders every identifier as recorded" do
          failures = entries.filter_map do |input, expected|
            rendered = Pubid::Evs.parse(input).to_s
            next if rendered == expected

            { original: input, rendered: rendered, expected: expected }
          rescue StandardError => e
            { original: input, error: "#{e.class}: #{e.message}" }
          end

          expect(failures).to be_empty,
                              "round-trip failures: #{failures.inspect}"
        end

        # The legacy urn:evs: URN carries the CEN-style "A"/"AC" face and
        # the "+NA" face only (lib/pubid/evs/urn.adoc: "no round-trip
        # promise"), so the assertion is the shared URN-stability one
        # (spec/support/urn_round_trip.rb): the URN re-parses to an
        # identifier that emits the same URN. The exact printed round trip
        # through the URN is asserted per designation in
        # designation_set_spec.rb.
        it "round-trips every identifier through its URN" do
          failures = entries.filter_map do |input, _expected|
            urn = Pubid::Evs.parse(input).to_urn
            back = Pubid.parse(urn, format: :urn)
            next if back.is_a?(Pubid::Evs::Identifier) && back.to_urn == urn

            { original: input, urn: urn, back: back.to_urn }
          rescue StandardError => e
            { original: input, error: "#{e.class}: #{e.message}" }
          end

          expect(failures).to be_empty,
                              "URN round-trip failures: #{failures.inspect}"
        end

        it "resolves every identifier through the global dispatcher" do
          failures = entries.filter_map do |input, expected|
            parsed = Pubid.parse(input)
            next if parsed.is_a?(Pubid::Evs::Identifier) &&
              parsed.to_s == expected

            { original: input, resolved: parsed.class.to_s }
          rescue StandardError => e
            { original: input, error: "#{e.class}: #{e.message}" }
          end

          expect(failures).to be_empty,
                              "dispatcher routing failures: #{failures.inspect}"
        end

        it "keeps every identifier equal across a hash round trip" do
          failures = entries.filter_map do |input, _expected|
            identifier = Pubid::Evs.parse(input)
            back = Pubid::Evs::Identifier.from_hash(identifier.to_hash)
            next if back == identifier

            { original: input, hash: identifier.to_hash, back: back.to_s }
          rescue StandardError => e
            { original: input, error: "#{e.class}: #{e.message}" }
          end

          expect(failures).to be_empty,
                              "hash round-trip failures: #{failures.inspect}"
        end
      end
    end
  end
end
