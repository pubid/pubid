# frozen_string_literal: true

module Pubid
  module Aia
    module Identifiers
      autoload :PartStandard, "#{__dir__}/identifiers/part_standard"
      autoload :MilitaryStandard, "#{__dir__}/identifiers/military_standard"
      autoload :Report, "#{__dir__}/identifiers/report"
      autoload :Specification, "#{__dir__}/identifiers/specification"
    end
  end
end
