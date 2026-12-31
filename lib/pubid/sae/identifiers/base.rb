# frozen_string_literal: true

module Pubid
  module Sae
    # Base SAE Identifier. Canonical name Pubid::Sae::Identifier. SAE has a single identifier class that IS the
    # document type, so this class is both the base and the only concrete type.
    # Handles every SAE document family (Components::Type::TYPES).
    class Identifier < ::Pubid::Identifier
      def self.parse(input)
        unless input.is_a?(String)
          raise Pubid::Errors::InvalidInputError,
                Pubid::INPUT_NOT_A_STRING_MESSAGE
        end

        if input.length > Pubid::MAX_INPUT_LENGTH
          raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
        end

        input = ::Pubid.utf8_input(input)

        parsed = Pubid::Parg::Model.bound(:sae, preparse(input))
        Builder.build(parsed)
      end

      # The spellings the baked 0.3.0 grammar cannot read, rewritten to the
      # canonical spelling it does (pubid#941). Every one is the same
      # document printed another way, so the identity is unchanged and the
      # canonical spelling is what `to_s` renders:
      #
      # - The joint ANSI Z26.1 spelling of the J3097 glazing standard: SAE's
      #   own product code is `SAEJ3097/ANSIZ26.1_202604`, where the code's
      #   canonical form is J3097Z26_202604 (both sit in MOBILUS's codes[]).
      # - The numeric series: `SAE1007A` (the MOBILUS product code) and the
      #   storefront's `SAE 1007A:2024` print the number with no family
      #   token. The canonical spelling carries the "SAE" family token the
      #   way the DOI-derived `SAE SAE1007A` does (the wave-4 TYPES row).
      # - The welded publisher mark of the BSI storefront's alternate
      #   designators (`SAEJ1349_202511:2025`, `SAEAS 1007M:2022`,
      #   `SAEAMS C27725E:2025`): the grammar requires the space after the
      #   SAE mark.
      # - The AS Amendment Record tail `AS12810AR-6`: the grammar's capture
      #   order (number, dash, tail) cannot print a dash after a tail, so
      #   the two segments are swapped (`AS12810-6AR`) and the builder puts
      #   them back in printed order (Builder#apply_series).
      JOINT_J3097_ANSI = %r{\ASAE ?J3097/ANSIZ26\.1}
      GLUED_NUMERIC = /\ASAE ?(?=\d)/
      GLUED_MARK = /\ASAE(?=[A-Z])/
      AMENDMENT_RECORD = /\A(SAE )AS ?(\d+)AR-(\d+)(?=[_:]|\z)/
      # relaton-data-bsi#2 / pubid-grammar#226 — the catalogue's residual
      # SAE spellings normalized to the canonical form:
      # - `SAE GEIAS E0001:2014` -> `SAE GEIA-STD-0001:2014`
      # - `SAE AIR 869B:08` -> `SAE AIR 869B:2008` (two-digit year)
      # - `SAE JSTD016_1995:2015` -> `SAE STD016:2015`
      # - `SAE ANSI B92.2M:1989` -> `SAE ANSIB92.2M:1989`
      GEIAS_STD = /\ASAE GEIAS E(\d{4})\b/
      AIR_TWO_DIGIT_YEAR = /\A(SAE AIR \d+[A-Z]*):(\d{2})\z/
      JSTD_STABILISED = "SAE JSTD016_1995:2015".freeze
      ANSI_SPACED = /\ASAE ANSI (?=[A-Z])/

      def self.preparse(string)
        string = string.sub(JOINT_J3097_ANSI, "SAE J3097Z26")
        string = string.sub(GLUED_NUMERIC, "SAE SAE")
        string = string.sub(GLUED_MARK, "SAE ")
        string = string.sub(GEIAS_STD, 'SAE GEIA-STD-\1')
        string = "SAE STD016:2015" if string == JSTD_STABILISED
        string = string.sub(AIR_TWO_DIGIT_YEAR) { "#{$1}:20#{$2}" }
        string = string.sub(ANSI_SPACED, "SAE ANSI")
        string.sub(AMENDMENT_RECORD, '\1AS\2-\3AR')
      end

      attribute :publisher, :string, default: -> { "SAE" }
      attribute :type, Sae::Components::Type
      # A plain :string, like every converted flavor. Sae::Components::Code was
      # a bare alias of the shared component and never carried more than
      # `value`, so this is a representation change only.
      attribute :number, :string
      # The revision letter (AMS4121J -> "J"), or USCAR's revision number
      # (USCAR2-6 -> "6"). Kept out of `number`, so every revision of a
      # document shares one index bucket and a reference without a revision
      # matches them all under `===`.
      attribute :revision, :string
      # The amendment of a revision: AS5259/7A_A1 -> "1".
      attribute :amendment, :string
      attribute :date, Sae::Components::Date
      # The reaffirmation mark ("SAE AMS 4676F:2017 (R2022)", "SAE AIR
      # 1569A:1993 (R07)") and the supersession mark ("SAE AS7222B:1998
      # (S2024)"). Each names another edition of the record, so each is
      # identity.
      attribute :reaffirmation, :string
      attribute :supersession, :string

      # A part (J2337/2) and an amendment (_A1) are other documents: a
      # reference without one names the document that has none.
      subset_strict :part, :amendment

      def self.type
        { key: :base, web: :standard, title: "Standard", short: "SAE" }
      end

      def year
        date&.year
      end

      def self.reaffirmation_attributes
        %i[reaffirmation]
      end

      # SAE encodes the document class (AS, ARP, AMS, AIR, J, …) in `type.abbr`,
      # not in `typed_stage.type_code`, so the generic mr_type returns nil.
      # Losslessness requires the type letter to appear in MR — without it,
      # `SAE J300` and `SAE AS300` would collide on `SAE.300.<year>`.
      # Lowercased to match the all-lowercase MR convention (issue #142).
      def mr_type
        type&.abbr&.to_s&.downcase
      end

      # The code after the type and its separator, without the date:
      # "4121J", "22520/45A", "5259/7A_A1", "2-6" (USCAR-2 Revision 6).
      # The renderer prints it after the type; the URN carries it as one
      # segment.
      def designation
        dash = dash_revision?
        code = number.to_s
        code += "-#{revision}" if revision && dash
        code += "/#{part}" if part
        code += revision.to_s if revision && !dash
        code += "_A#{amendment}" if amendment
        code
      end

      # A revision after a part (AS22520/45A) is the part document's
      # revision, so dropping the part drops it too. Without this,
      # `exclude(:part)` would turn it into revision A of the base document
      # (AS22520A) and `matches?(other, ignore: [:part])` would pair the two.
      def exclude(*args)
        args += [:revision] if part && args.include?(:part)
        super
      end

      # A numbered revision of a USCAR family (USCAR-2-6). A letter revision
      # (USCAR3A) prints glued, as in every other family.
      def dash_revision?
        Sae::Components::Type::DASH_REVISION.include?(type&.abbr.to_s) &&
          revision.to_s.match?(/\A\d+\z/)
      end

      # Each segment carries a letter, so a dash number (J1939-71 ->
      # "1939-71") never collides with a part (J1939/71 -> "1939-p71").
      def mr_number_with_part
        return nil unless number

        segments = [number]
        segments << "p#{part}" if part
        segments << "r#{revision}" if revision
        segments << "a#{amendment}" if amendment
        segments.join("-").downcase
      end
    end

  end
end
