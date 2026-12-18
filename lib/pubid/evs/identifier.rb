# frozen_string_literal: true

module Pubid
  module Evs
    # An EVS identifier: the national prefix ("EVS" / "prEVS") over a CEN
    # adoption, an ISO/IEC adoption, or a plain Estonian standard, plus the
    # EVS-list supplements and the language code.
    #
    #   "EVS-EN 18216:2026"            (base: EN 18216:2026)
    #   "EVS-EN ISO 9001:2015/A1:2024" (base: EN ISO 9001:2015/A1:2024)
    #   "EVS-ISO 9001:2015"            (intl_org: ISO)
    #   "EVS-ISO/IEC 20000-1:2013"     (intl_org: ISO/IEC)
    #   "EVS-ISO 28000:2022+A1:2024"   (intl_org: ISO; the amendment is its own)
    #   "EVS-IEC 62368-1:2020"         (intl_org: IEC)
    #   "EVS 921:2019", "EVS-TS 1:2019"
    #
    # Shared supplements (pubid#517-list): the national annex ("+NA:2010" /
    # "/NA"), the AMD and COR spellings, and the trailing language code
    # (" et" / " en" / " et-en"). The supplement separators are semantic
    # ("+X" a full standard plus the supplement, "/X" the supplement only)
    # and are preserved as captured.
    class Identifier < ::Pubid::Identifier
      # Spelling-only values, the facets of the pubid-scheme URN: `==`,
      # `hash` and `===` skip them (Pubid::EqualityIgnored, issue #656).
      # A supplement's own separator is ignored inside the supplement.
      equality_ignored :separator

      attribute :base, ::Pubid::Identifier, polymorphic: true
      # "-", " " or "/" — preserves the printed separator ("EVS-EN" vs
      # "EVS EN", and the slash of the typed plain standard "EVS/TS 1:2025")
      attribute :separator, :string, default: -> { "-" }
      attribute :draft_prefix, :boolean, default: -> { false }
      attribute :language, :string

      # The EVS-level supplement list, in printed order (pubid#826): the
      # national annex ("+NA:2010" / "/NA"), the AMD and COR spellings, and
      # the CEN-style A/AC faces a direct ISO/IEC adoption carries itself.
      # An EN adoption's own "+" run is consumed by the CEN spine inside
      # `base`; what lands here is everything the EVS list adds — a chain of
      # amendments with the national annex interleaved ("+A1+NA+A2:2021").
      attribute :supplements, Supplement, collection: true, default: -> { [] }

      # The per-kind readers of the list, for the callers that read one
      # supplement of a kind (relaton's `HitCollection#consolidated?` reads
      # `amd_separator` and `cor_separator`). They are READERS over the list
      # and not storage: the list is the model, a chain carries more than one
      # amendment, and these name the first of each kind. A caller that cares
      # about a chain reads `supplements`.
      def amd_separator
        first_supplement(&:amendment?)&.separator
      end

      def amd_kind
        first_supplement(&:amendment?)&.kind
      end

      def amd_number
        first_supplement(&:amendment?)&.number
      end

      def amd_year
        first_supplement(&:amendment?)&.year
      end

      def cor_separator
        first_supplement(&:corrigendum?)&.separator
      end

      def cor_kind
        first_supplement(&:corrigendum?)&.kind
      end

      def cor_number
        first_supplement(&:corrigendum?)&.number
      end

      def cor_year
        first_supplement(&:corrigendum?)&.year
      end

      def na_separator
        first_supplement(&:national_annex?)&.separator
      end

      def na_year
        first_supplement(&:national_annex?)&.year
      end

      # True when a "+" supplement is printed: the full standard plus its
      # supplements, as against the supplement alone (relaton keys its
      # consolidated-record slug on this).
      #
      # @return [Boolean]
      def consolidated?
        supplements.any? { |supplement| supplement.separator == "+" }
      end

      def to_s(**opts)
        render(format: :human, **opts)
      end

      # The EVS-level supplements are value objects (`Supplement`), not
      # identifiers, so `Pubid::Identifier#exclude` never recurses into them.
      # `:supplement_year` clears each supplement's own year (every kind,
      # the same key pubid-ts `supplementUndatedNorm` builds); a bare
      # `:year` keeps them, as it keeps an amendment's own year.
      def exclude(*args)
        result = super
        return result unless args.include?(:supplement_year)

        result.supplements = result.supplements.map { |s| strip_year(s) }
        result
      end

      # Every EVS form starts with the `EVS` publisher, welded to an adopted
      # designation by a dash (`EVS-EN 18216:2026`); `with_publisher: false`
      # leaves the adopted designation (`EN 18216:2026`).
      def publisher_prefixes
        ["EVS"]
      end

      def self.parse(string)
        unless string.is_a?(String)
          raise Pubid::Errors::InvalidInputError,
                Pubid::INPUT_NOT_A_STRING_MESSAGE
        end

        if string.length > Pubid::MAX_INPUT_LENGTH
          raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
        end

        string = ::Pubid.utf8_input(string)

        Pubid::Evs.parse(string)
      end

      private

      # The first supplement of the list that the block selects.
      def first_supplement(&selector)
        supplements.find(&selector)
      end

      def strip_year(supplement)
        return supplement unless supplement.year

        Supplement.new(
          separator: supplement.separator,
          kind: supplement.kind,
          number: supplement.number,
          year: nil,
        )
      end
    end
  end
end
