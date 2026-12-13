# frozen_string_literal: true

module Pubid
  module Iec
    # Generates IEC URNs in the positional format used as ground truth by
    # relaton-data-iec:
    #
    #   urn:iec:std:{authority}:{number}[-{part}[-{subpart}]]
    #       :{date}:{stage-or-type}:{deliverable}:{language}{adjuncts}
    #
    # e.g. +urn:iec:std:iec:60050-102:2007:::+. Absent trailing slots are
    # emitted as empty fields. The all-parts series URN is the one exception:
    # a bare series omits the language slot (8 fields).
    #
    # A title-bearing publication (pubid#830) prints its title in the number
    # slot and its type's own token in the type slot, both in the printed
    # case: +urn:iec:std:iec:AI:2018-10:White Paper::+,
    # +urn:iec:std:iec:MSWtE:2023-04:tmop::+ (TITLE_BEARING_TYPE_TOKENS).
    #
    # This used to be a port of relaton-iec's +code_to_urn+, which regex-scraped
    # +identifier.to_s+. Three defects followed from reading the printed form:
    # the stage was folded into the authority slot (+urn:iec:std:iec-np:...+),
    # the edition was never emitted, and the regex was unanchored, so any type
    # token outside its hard-coded list consumed the publisher instead
    # (+IEC/DTS 62271-1+ became +urn:iec:std:dts:62271-1::::+, and every
    # +IECEE TRF ...+ keyed +urn:iec:std:trf:...+). The generator now reads the
    # identifier's own components. The slot ORDER is unchanged, because the
    # published corpus uses it. See issue #360 item 4.
    class UrnGenerator < Pubid::UrnGenerator::Base
      URN_CONTEXT = Rendering::RenderingContext.urn.freeze
      private_constant :URN_CONTEXT

      # Type codes that occupy the type slot. `is` and `trf` render empty
      # there, as they always have. `tec` and `wp` never appear in the corpus
      # but the legacy grammar accepted them, so they stay recognised.
      TYPE_SLOT_CODES = %w[tr ts pas srd guide tec wp].freeze

      # The title-bearing publications (pubid#830) — keyed by class name,
      # like ADJUNCT_TOKENS — and the token each one prints in the type
      # slot. They number their documents by TITLE, and their published
      # `urn:iec:std:` values (relaton-data-iec) carry that title verbatim
      # in the number slot: its case and its spaces kept, an inner colon
      # included ("urn:iec:std:iec:IoT:WSN:2014-11:White Paper::",
      # "urn:iec:std:iec:DC power distribution:2022-10:sttr::"). The
      # White Paper alone spells its token out; the other three carry
      # their type codes. A title-bearing document resolves here before
      # the generic type_code lookup in type_token.
      TITLE_BEARING_TYPE_TOKENS = {
        "WhitePaper" => "White Paper",
        "SocietalTechnologyTrendReport" => "sttr",
        "TechnologyReport" => "tec",
        "TechnologyAndMarketOutlookPaper" => "tmop",
      }.freeze

      # The slots of the positional URN (see generate) that keep the
      # printed case for a title-bearing publication: the number slot,
      # which holds the title, and the type slot, which holds the White
      # Paper's spelled-out token.
      CASED_SLOTS = [4, 6].freeze

      # Deliverable markers occupying the deliverable slot. "ser" reaches this
      # list as a spelled-out VAP code ("IEC 60034:2026 SER"), which is not the
      # same thing as the `all_parts` series form handled below.
      DELIVERABLES = %w[cmv csv exv prv rlv ser].freeze

      # Supplement classes that contribute an adjunct, and the token each one
      # writes into it.
      ADJUNCT_TOKENS = {
        "Amendment" => "amd",
        "Corrigendum" => "cor",
        "InterpretationSheet" => "ish",
      }.freeze

      # The series URN of the document: "ser" takes the deliverable slot.
      # {Identifiers::AllParts} calls it with the document, because the
      # document itself carries no all-parts mark.
      def generate_series
        @series = true
        generate
      end

      def generate
        doc = document
        return nil if doc.nil?

        num = number_slot(doc)
        return nil if num.nil? || num.empty?

        slots = ["urn", "iec", "std", authority(doc), num,
                 date_slot(doc), stage_or_type_slot(doc), deliverable_slot]
        adjuncts = adjunct_slots(identifier)
        language = language_slot
        slots << language unless bare_series?(slots, adjuncts, language)

        join_urn(slots + adjuncts, title_bearing_token(doc))
      end

      private

      # Every published URN is lower-case throughout, with one exception:
      # a title-bearing publication's (pubid#830) number slot — its title
      # — and type slot — the White Paper's spelled-out token — keep the
      # printed case ("urn:iec:std:iec:MSWtE:2023-04:tmop::"). The slots
      # are positional, so the two are addressed by index; every other
      # slot of such a URN lower-cases like any other (the authority
      # "iec", an edition "ed-1").
      def join_urn(fields, title_token)
        return fields.join(":").downcase unless title_token

        fields.each_with_index.map do |field, index|
          CASED_SLOTS.include?(index) ? field : field.downcase
        end.join(":")
      end

      # The number slot of the URN: the designation with its spaces
      # hyphenated — a URN carries no spaces, and a few document numbers
      # are multi-word ("DIR 1 IEC SUP") — or a title-bearing
      # publication's TITLE printed verbatim, its spaces and inner colons
      # included, as the published rows carry it (pubid#830).
      def number_slot(doc)
        segment = number_segment(doc)
        return segment if segment.nil? || title_bearing_token(doc)

        segment.gsub(/\s+/, "-")
      end

      # The type-slot token of a title-bearing publication, or nil for
      # every other document.
      def title_bearing_token(doc)
        TITLE_BEARING_TYPE_TOKENS[doc.class.name.split("::").last]
      end

      # The document the URN names: the origin standard, with every amendment,
      # corrigendum, consolidation, VAP and fragment layer peeled off. Those
      # layers are what the adjunct and deliverable slots record.
      #
      # A CISPR test report form carries no number of its own — the document it
      # reports on sits in `cispr_identifier`, and that is what the URN has
      # always named.
      def document
        doc = identifier.respond_to?(:root) ? identifier.root : identifier
        return doc if doc.nil? || number_segment(doc)

        maybe_of(doc, :cispr_identifier) || doc
      end

      # A publisher body may carry a space ("IEC CA", "IECQ CS", "IECQ OD").
      # The published corpus records only the last token for those
      # (+urn:iec:std:ca:01:2017:::+), which is what the old whitespace-
      # splitting regex produced. Keeping that spelling is what keeps those
      # rows byte-identical; correcting it to "iec-ca" would need a data
      # migration first.
      def authority(doc)
        publishers = [doc.publisher] + Array(doc.copublishers)
        publishers.compact.map { |p| p.body.to_s.split(/\s+/).last.to_s }
          .reject(&:empty?).join("-")
      end

      def number_segment(doc)
        return nil unless doc.respond_to?(:number) && doc.number

        segment = [doc.number, maybe_of(doc, :part), maybe_of(doc, :subpart)]
          .compact.map(&:to_s).reject(&:empty?).join("-")
        return nil if segment.empty?

        segment
      end

      # `Components::Date#render` under a URN context deliberately drops the
      # month, which is the ISO convention. IEC keeps the precision it was
      # given ("IEC CA 01:2025-10" keys ...:2025-10:...), so this reads the
      # printed form.
      def date_slot(doc)
        maybe_of(doc, :date).to_s
      end

      # The stage slot and the type slot are the same slot, and a draft of a
      # typed document has both. Both are kept, type first
      # ("ts-stage-50.00"), because the harmonized codes are shared across
      # types: dropping the type would make a draft TS, a draft TR and a draft
      # International Standard collide, and `parse_urn` would resolve every one
      # of them to an International Standard.
      def stage_or_type_slot(doc)
        type = type_token(doc)
        stage = stage_token(doc)

        return type if stage.nil?

        [type, stage].reject { |t| t.nil? || t.empty? }.join("-")
      end

      def type_token(doc)
        # A title-bearing publication prints its own token (pubid#830).
        token = title_bearing_token(doc)
        return token if token

        ts = maybe_of(doc, :typed_stage)
        code = ts&.type_code.to_s.downcase
        TYPE_SLOT_CODES.include?(code) ? code : ""
      end

      # nil when the document is published (or carries no stage at all), so the
      # slot keeps holding the bare type token for every published row.
      def stage_token(doc)
        stage = maybe_of(doc, :typed_stage)&.to_stage || maybe_of(doc, :stage)
        harmonized = stage&.harmonized_stages&.first.to_s
        return nil if harmonized.empty?
        return nil if published_stage?(stage)

        "stage-#{harmonized}"
      end

      def published_stage?(stage)
        stage.stage_code.to_s == "published"
      end

      # A deliverable code owns the slot; the edition takes it only when there
      # is none.
      def deliverable_slot
        return "ser" if @series

        vap = vap_codes
        return vap unless vap.empty?

        edition = maybe_of(identifier, :edition)
        return "" unless edition&.number

        edition.render(context: URN_CONTEXT).to_s
      end

      # A deliverable sits on the VAP layer, which is not always the outermost
      # one: "IEC 60079-10-1:2020 CMV/COR1:2021" is a corrigendum wrapping the
      # CMV, so the codes have to be looked for down the chain.
      def vap_codes
        codes = find_down(:vap)
        return "" unless codes

        Array(codes).map { |c| c.to_s.downcase }
          .select { |c| DELIVERABLES.include?(c) }.join("-")
      end

      # First non-empty value of `attribute` from the outermost identifier
      # inwards.
      def find_down(attribute)
        id = identifier
        while id
          value = maybe_of(id, attribute)
          return value unless value.nil? ||
            (value.respond_to?(:empty?) && value.empty?)

          id = maybe_of(id, :base) ||
            Array(maybe_of(id, :identifiers)).first
        end
        nil
      end

      def language_slot
        langs = maybe_of(identifier, :languages)
        return "" unless langs&.any?

        langs.map { |l| l.code.to_s }.join("-")
      end

      # A bare, undated, stage- and language-less all-parts series drops the
      # trailing empty language slot, matching the canonical relaton-data-iec
      # form urn:iec:std:iec:80000:::ser. A dated series, or one carrying a
      # stage, keeps the slot.
      def bare_series?(slots, adjuncts, language)
        slots.last == "ser" && slots[5, 2].all? { |s| s.to_s.empty? } &&
          adjuncts.empty? && language.empty?
      end

      # Walks the identifier tree for the amendment / corrigendum /
      # interpretation-sheet layers, innermost first. A member of a
      # consolidated identifier carries the "plus" relation marker, which the
      # printed form spells "+".
      def adjunct_slots(id)
        return [] if id.nil?

        case id.class.name.split("::").last
        when "ConsolidatedIdentifier"
          members = Array(id.identifiers)
          adjunct_slots(members.first) +
            members.drop(1).flat_map { |m| adjunct_fields(m, plus: true) }
        when *ADJUNCT_TOKENS.keys
          adjunct_slots(id.base) + adjunct_fields(id, plus: false)
        else
          adjunct_slots(id.respond_to?(:base) ? id.base : nil)
        end
      end

      def adjunct_fields(id, plus:)
        token = ADJUNCT_TOKENS[id.class.name.split("::").last]
        return adjunct_slots(id.respond_to?(:base) ? id.base : nil) unless token

        # The supplement's dotted sub-number rides its number slot
        # ("amd:2.3:2022"; pubid#725): ISO's official URN keeps the facet
        # through its version atom, and this scheme has no version slot,
        # so the number slot carries the designation as printed. The
        # parser rebuilds "/AMD2.3:2022" from the slot, which re-parses
        # losslessly.
        number = id.number.to_s
        iteration = maybe_of(id, :stage_iteration)
        number += ".#{iteration}" if iteration

        [plus ? "plus" : "", token, number,
         maybe_of(id, :date)&.render(context: URN_CONTEXT).to_s]
      end

      # Not every IEC class declares every attribute, and a wrapper may not
      # declare one its base does. The `respond_to?` guard covers the missing
      # attribute; the rescue covers an attribute that exists but nil-chases
      # while resolving — `SupplementIdentifier#number` runs `ensure_base` and
      # reads through a base that may not be built yet. It is deliberately
      # narrow: a broader rescue would swallow a real bug into a silently
      # empty URN slot instead of failing loudly.
      def maybe_of(id, attribute)
        return nil unless id.respond_to?(attribute)

        id.public_send(attribute)
      rescue NoMethodError
        nil
      end
    end
  end
end
