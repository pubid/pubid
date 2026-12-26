# frozen_string_literal: true

module Pubid
  module AsdStan
    # Official-ish URN of an ASD-STAN identifier (pubid-invented; ASD-STAN
    # has no registered namespace):
    #
    #   ASD-STAN prEN 4650 P3              → urn:asd-stan:pren:4650:p3
    #   ASD-STAN prEN 9100:2018            → urn:asd-stan:pren:9100:2018
    #   ASD-STAN prEN 3014 P4-Corrigendum 1 → urn:asd-stan:pren:3014:p4:cor.1
    #   ASD-STAN EN 9110:2017              → urn:asd-stan:en:9110:2017
    #   ASD-STAN TR 9255 P2                → urn:asd-stan:tr:9255:p2
    #   S1000D Issue 6.0                   → urn:asd-stan:ips:1000:letter.d:issue.6.0
    #   S2000M 3.1                         → urn:asd-stan:ips:2000:letter.m:issue.3.1
    #   ASD-STE100 Issue 8                 → urn:asd-stan:ste:100:issue.8
    #   SM-0001 Issue C                    → urn:asd-stan:sms:0001:issue.c
    #   SM-0001.01                         → urn:asd-stan:sms:0001:supp.01
    class UrnGenerator < Pubid::UrnGenerator::Base
      def generate
        parts = ["urn", "asd-stan", identifier.class.type[:key].to_s,
                 identifier.number.to_s]
        parts << identifier.year.to_s if identifier.year
        parts << "p.#{identifier.provisional_edition}" if
          identifier.provisional_edition
        if identifier.corrigendum
          parts << (identifier.corrigendum_number ? "cor.#{identifier.corrigendum_number}" : "cor")
        end
        parts << "letter.#{identifier.spec_letter}" if identifier.spec_letter
        parts << "issue.#{identifier.issue}" if identifier.issue
        parts << "supp.#{identifier.supplement}" if identifier.supplement
        parts.join(":")
      end
    end
  end
end
