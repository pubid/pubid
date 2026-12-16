# frozen_string_literal: true

require "spec_helper"
require_relative "../../support/urn_round_trip"

RSpec.describe Pubid::Bsh::UrnParser do
  it_behaves_like "flavor URN round-trip", Pubid::Bsh, [
    "BSH 20061",
    "BSH 5000",
    "BSH 00000",
  ]
end
