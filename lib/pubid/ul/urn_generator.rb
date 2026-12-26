# frozen_string_literal: true

module Pubid
  module Ul
    # Official-ish URN of a UL identifier (pubid-invented; UL has no
    # registered namespace):
    #
    #   UL 62368-1        → urn:ul:62368-1:standard
    #   UL 62368-1:2020   → urn:ul:62368-1:2020:standard
    class UrnGenerator < Pubid::UrnGenerator::Base
      def generate
        parts = ["urn", "ul"]
        parts << identifier.number.to_s if identifier.number
        parts << identifier.year.to_s if identifier.year
        parts << identifier.class.type[:key].to_s if identifier.class.respond_to?(:type)
        parts.join(":")
      end
    end
  end
end
