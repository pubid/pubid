# frozen_string_literal: true

module Pubid
  module Evs
    # One item of the EVS-level supplement list: the national annex, the AMD
    # amendment, the COR corrigendum, the IS face, and the CEN-style A/AC
    # faces a direct ISO/IEC adoption carries itself.
    #
    #   "+A1:2024"    {separator: "+", kind: "A", number: "1", year: "2024"}
    #   " AMD1:2014"  {separator: " ", kind: "AMD", number: "1", year: "2014"}
    #   "+NA:2010"    {separator: "+", kind: "NA", year: "2010"}
    #   "/IS1:2009"   {separator: "/", kind: "IS", number: "1", year: "2009"}
    #
    # The separator is semantic ("+X" a full standard plus the supplement,
    # "/X" the supplement only, " X" the space spelling) and prints as
    # captured; `==` skips it (Pubid::EqualityIgnored), so the same
    # supplement written with another separator is the same supplement.
    #
    # The list is a collection of these (pubid#826): the EVS shop sells
    # chains of two to seven amendments and interleaves the national annex
    # among them, which one slot per kind could not express.
    class Supplement < Lutaml::Model::Serializable
      include ::Pubid::EqualityIgnored
      include ::Pubid::SubsetMatch

      equality_ignored :separator

      # The amendment words: "A" (the CEN-style face), "AMD" (the EVS
      # list's own spelling, which alone takes the space separator) and
      # "prA" (the draft amendment, "EVS-ISO 6107:2021/prA1").
      AMENDMENT_KINDS = %w[A AMD prA].freeze
      # The corrigendum words: "AC" (the CEN-style face) and "COR".
      CORRIGENDUM_KINDS = %w[AC COR].freeze
      NATIONAL_ANNEX_KIND = "NA".freeze
      # The IS face ("/IS1:2009"): the shop presents it as a corrigendum to
      # the base standard, but the printed word is its own, so the kind is
      # the word and renders as captured.
      IS_KIND = "IS".freeze

      attribute :separator, :string
      attribute :kind, :string
      attribute :number, :string
      attribute :year, :string

      # @return [Boolean]
      def amendment?
        AMENDMENT_KINDS.include?(kind)
      end

      # @return [Boolean]
      def corrigendum?
        CORRIGENDUM_KINDS.include?(kind)
      end

      # @return [Boolean]
      def national_annex?
        kind == NATIONAL_ANNEX_KIND
      end

      # The printed face: the separator, the word, the ordinal, the date.
      #
      # @return [String]
      def to_s
        face = +"#{separator}#{kind}"
        face << number.to_s if number
        face << ":#{year}" if year
        face
      end
    end
  end
end
