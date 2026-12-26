# frozen_string_literal: true

module Pubid
  module AsdStan
    module Identifiers
      # The ASD safety-management-system (SMS) series, printed with the SM
      # marker, a dash and a zero-padded number; the acceptance supplement
      # carries a dotted supplement number:
      #
      # - SM-0001
      # - SM-0001 Issue C
      # - SM-0001.01
      class SafetyManagementStandard < Pubid::AsdStan::Identifier
        attribute :publisher, Components::Publisher, default: -> {
          Components::Publisher.new(body: "ASD")
        }

        def self.type
          { key: :sms, title: "Safety Management Standard", short: "SM" }
        end
      end
    end
  end
end
