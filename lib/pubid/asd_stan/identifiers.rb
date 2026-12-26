# frozen_string_literal: true

module Pubid
  module AsdStan
    module Identifiers
      autoload :ProposedEuropeanStandard, "#{__dir__}/identifiers/proposed_european_standard"
      autoload :EuropeanStandard, "#{__dir__}/identifiers/european_standard"
      autoload :TechnicalReport, "#{__dir__}/identifiers/technical_report"
      autoload :IpsSpecification, "#{__dir__}/identifiers/ips_specification"
      autoload :SimplifiedTechnicalEnglish, "#{__dir__}/identifiers/simplified_technical_english"
      autoload :SafetyManagementStandard, "#{__dir__}/identifiers/safety_management_standard"
    end
  end
end
