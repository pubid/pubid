# frozen_string_literal: true

module Pubid
  module Idf
    # Parses IDF URNs back into identifiers.
    #
    # UrnGenerator emits: `urn:idf:{number}:{year}:` with a trailing empty
    # field (a known quirk of the generator); the stage iteration, a typed
    # stage or the languages follow, and a supplement URN is its base's URN
    # plus the supplement layer (pubid#827).
    #
    # Examples:
    # - urn:idf:87:2019:             → IDF 87:2019
    # - urn:idf:100:                 → IDF 100
    # - urn:idf:254:2022:rm          → IDF/RM 254:2022
    # - urn:idf:146:2003:amd:1:2023  → IDF 146:2003/AMD 1:2023
    class UrnParser < Pubid::UrnParser::Base
      SUPPLEMENT_TYPES = %w[amd cor].freeze

      def parse_urn(urn)
        parts = split_parts(strip_namespace(urn)).reject(&:empty?)

        number = take_number(parts)
        year = digits?(parts.first) ? parts.shift : nil
        iteration = take_iteration(parts)

        text = base_text(number, year, iteration, parts)
        text += supplement_text(parts)
        text += language_text(parts)
        flavor_parse(text)
      end

      private

      def digits?(segment)
        segment.to_s.match?(/\A\d+\z/)
      end

      # "146", then its part and subpart segments ("-1", "-3").
      def take_number(parts)
        number = parts.shift.to_s
        number += parts.shift.to_s while parts.first.to_s.start_with?("-")
        number
      end

      def base_text(number, year, iteration, parts)
        text = "IDF"
        if (typed_stage = base_stage_token(parts))
          text += "/#{typed_stage.abbr.first}"
          parts.shift
        end
        text += " #{number}"
        text += ".#{iteration}" if iteration
        text += ":#{year}" if year
        text
      end

      # The base's typed stage ("rm", "pwi"), when its token follows — a
      # supplement's own type token is not the base's stage. The lookup
      # runs first: a two-letter stage ("cd") would otherwise read as a
      # language code.
      def base_stage_token(parts)
        return nil if parts.empty? || SUPPLEMENT_TYPES.include?(parts.first)

        stage_token(parts.first)
      end

      # The supplement layer: "/AMD 1[.2][:2023]".
      def supplement_text(parts)
        return "" unless SUPPLEMENT_TYPES.include?(parts.first)

        text = "/#{parts.shift.upcase} #{parts.shift}"
        iteration = take_iteration(parts)
        text += ".#{iteration}" if iteration
        text += ":#{parts.shift}" if digits?(parts.first)
        text
      end

      # The language tail: "(en,fr)".
      def language_text(parts)
        return "" unless languages_token?(parts.first)

        "(#{parts.shift})"
      end

      # Consumes a leading "iter-N" segment and returns N, else nil.
      def take_iteration(parts)
        match = parts.first.to_s.match(/\Aiter-(\d+)\z/)
        return nil unless match

        parts.shift
        match[1]
      end

      # The language tail of the URN ("en", "en,fr").
      def languages_token?(segment)
        segment.to_s.match?(/\A[a-z]{2}(,[a-z]{2})*\z/i)
      end

      # The typed stage a URN's type token names: the token carries no
      # spaces ("awirm" names "AWI RM").
      def stage_token(token)
        upcased = token.to_s.upcase
        Pubid::Idf.all_typed_stages.find do |stage|
          stage.abbr.any? { |abbr| abbr.to_s.upcase.delete(" ") == upcased }
        end
      end
    end
  end
end
