# frozen_string_literal: true

require "rspec"
require_relative "../../../lib/pubid/idf"
require_relative "../../support/urn_round_trip"

RSpec.describe Pubid::Idf::UrnParser do
  it_behaves_like "flavor URN round-trip", Pubid::Idf, [
    "IDF 87:2019",
    "IDF 100",
    # The typed stage, the part and subpart, the stage iteration and the
    # language tail all reach the URN (pubid#827).
    "IDF/RM 254:2022",
    "IDF/PWI 150:2023",
    "IDF/AWI RM 123:2020",
    "IDF 124-2-3:2005",
    "IDF 123.2:2010",
    "IDF/CD 123.2",
    "IDF 146:2003(en,fr)",
    # A supplement URN is its base's URN plus the supplement layer.
    "IDF 146:2003/AMD 1:2023",
    "IDF 150:1990/AMD 1:2023",
    "IDF 148-1:2008/COR 1:2009",
    "IDF/RM 254:2022/AMD 1:2023",
    "IDF 146:2003/AMD 1.2:2023(en)",
  ]
end
