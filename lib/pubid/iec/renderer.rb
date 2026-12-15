# frozen_string_literal: true

module Pubid
  module Iec
    # Human-readable renderer for IEC identifiers.
    #
    # Components are accessed only through `component.render(context:)`.
    #
    # Produces strings like:
    #   "IEC 60038:2009"
    #   "IEC/CD 60038"
    #   "IEC 60038:2009/AMD1:2011"
    #   "IEC 60038-1/FDAM 1"  (draft supplement: spaced ballot face)
    #   "IEC 60529:1989+AMD1:1999 CSV"
    #
    # The renderer is registered as the `:human` format in the IEC format
    # registry and invoked via `render(format: :human)`.
    #
    # For simple (non-wrapper) identifiers, the renderer delegates to the
    # identifier's own `publisher_portion` / `number_portion` helpers so that
    # per-type overrides (e.g. TR, TS, Guide) continue to work without
    # duplication.  Wrapper types (Consolidated, VAP, Sheet, Fragment,
    # Supplement, WorkingDocument, TestReportForm) have rendering logic
    # here because their structure differs fundamentally.
    class Renderer < ::Pubid::Renderers::Base
      def render(context: nil, **opts)
        id = @id

        case id
        when Identifiers::ConsolidatedIdentifier
          render_consolidated(id, opts, context)
        when Identifiers::VapIdentifier
          render_vap(id, opts, context)
        when Identifiers::SheetIdentifier
          render_sheet(id, opts, context)
        when Identifiers::FragmentIdentifier
          render_fragment(id, opts, context)
        when Identifiers::WorkingDocument
          render_working_document(id, context)
        when Identifiers::TechnicalGroup
          render_technical_group(id, context)
        when Identifiers::TestReportForm
          render_test_report_form(id, context)
        when SupplementIdentifier
          render_supplement(id, opts, context)
        else
          render_single(id, opts, context)
        end
      end

      private

      def render_single(id, opts, context)
        parts = []
        parts << id.publisher_portion
        parts << id.number_portion

        if id.is_a?(Identifiers::Base)
          parts << " #{id.edition.render(context:)}" if id.edition&.number
        elsif opts[:with_edition] && id.edition&.number
          parts << " #{id.edition.render(context:)}"
        end

        # VAP codes live on VapIdentifier (rendered in render_vap), not Base.

        if id.is_a?(Identifiers::Base) && id.database
          parts << " DB"
        end


        result = parts.compact.join

        result << id.language_portion(lang_single: opts[:lang_single]) if id.languages&.any?

        result
      end

      def render_supplement(id, opts, context)
        id.ensure_base

        if id.synthetic_base?
          render_supplement_standalone(id, context)
        elsif id.base
          render_supplement_attached(id, opts, context)
        else
          render_single(id, opts, context)
        end
      end

      def render_supplement_standalone(id, context)
        # This is a second, independent publisher/stage join that
        # SingleIdentifier#publisher_portion never reaches. It follows the same
        # house style: the slash separates copublishers, and a SPACE separates
        # the publisher from the stage abbreviation. See issue #360 item 2.
        parts = []

        if id.publisher
          publishers = [id.publisher.render(context:)]
          if id.copublishers&.any?
            publishers += id.copublishers.map { |c| c.render(context:) }
          end
          parts << publishers.join("/")
        end

        abbr = id.typed_stage.abbr.first
        number_str = id.base.number.to_s
        number_str += "-#{id.number}" if id.number
        number_str += "-#{id.subpart}" if id.subpart
        parts << "#{abbr} #{number_str}"

        result = parts.join(" ")
        result += ":#{id.date.render(context:)}" if id.date
        result += " #{id.edition.render(context:)}" if id.edition&.number
        result
      end

      def render_supplement_attached(id, opts, context)
        parts = []
        parts << id.base.to_s(**opts)

        abbr = id.typed_stage.abbr.first.upcase
        supp_part = "/#{abbr}#{ballot_number_separator(id)}#{id.number}"
        # The dotted sub-number rides the supplement's own designation,
        # before the date ("/DAM 2.3:2022"; pubid#725) — the spaced ballot
        # faces the #724 ruling named print it, and dropping it here would
        # silently renumber the supplement again.
        supp_part += ".#{id.stage_iteration.render(context:)}" if id.stage_iteration
        supp_part += ":#{id.date.render(context:)}" if id.date
        parts << supp_part

        parts << " #{id.edition.render(context:)}" if id.edition&.number

        parts.join
      end

      # Draft-stage supplements carry the ballot face: stage token, SPACE,
      # number ("60038-1/FDAM 1", "60038-1/DCOR 1.3") — the spaced
      # citation form the stored twins carry (the ISO corpus holds
      # /FDAM 1, /PDAM 1, /FPDAM 2, /DAM 2.3:2022, /DCOR 1.3, /DISH 1 …;
      # the published faces have no spaced twin). The published stages
      # (stage_code :published — Amd/Cor/ISH) keep the glued
      # corpus-dominant face ("60038-1/AMD1:2011"). The separator only
      # rides when there is a number, so a numberless supplement renders
      # the bare stage token on either side.
      def ballot_number_separator(id)
        return "" unless id.number
        return "" if id.typed_stage.stage_code.to_s == "published"

        " "
      end

      def render_consolidated(id, opts, _context)
        id.identifiers.map.with_index do |sub_id, idx|
          if idx.zero?
            sub_id.to_s(**opts)
          elsif sub_id.is_a?(Identifiers::Amendment)
            render_consolidated_amendment(sub_id)
          elsif sub_id.is_a?(Identifiers::Corrigendum)
            render_consolidated_corrigendum(sub_id)
          else
            "+#{sub_id.to_s(**opts)}"
          end
        end.join
      end

      def render_consolidated_amendment(id)
        if id.date&.present?
          "+AMD#{id.number}:#{id.date.render}"
        else
          "+AMD#{id.number}"
        end
      end

      def render_consolidated_corrigendum(id)
        if id.date&.present?
          "+COR#{id.number}:#{id.date.render}"
        else
          "+COR#{id.number}"
        end
      end

      def render_vap(id, opts, context)
        parts = []

        parts << id.base.to_s(**opts.merge(with_edition: false))
        parts << " #{id.vap.join('-')}" if id.vap&.any?
        parts << " #{id.edition.render(context:)}" if id.edition&.number

        parts.compact.join
      end

      def render_sheet(id, opts, context)
        parts = []
        parts << id.base.to_s(**opts)
        parts << "/#{id.sheet_number}"
        parts << ":#{id.year}" if id.year
        # The sheet face's own edition ("IEC TS 60695-2-4/2:1994 ED1";
        # pubid-grammar#188) prints after the sheet year, where the sheet's
        # citation writes it — the base's edition slot (rendered inside
        # base.to_s above) is a different document's.
        parts << " #{id.edition.render(context:)}" if id.edition&.number
        parts.join
      end

      def render_fragment(id, opts, context)
        parts = []
        parts << id.base.to_s(**opts)

        parts << if fragment_notation(id) == "FRAGC"
                   "/FRAGC#{id.fragment_number}"
                 else
                   "/FRAG#{id.fragment_number}"
                 end

        parts << " #{id.edition.render(context:)}" if id.edition&.number

        parts.join
      end

      # The corrigendum-fragment face prints "FRAGC" only for the NUMBERED
      # fragment of a corrigendum: the grammar's ("C" 1*digit) predicate
      # keeps "C"+digits out of the letter codes, so a digit-led designation
      # on a corrigendum base is the FRAGC notation. A letter-coded
      # designation is the FRAG face its token declares, whatever the base's
      # class — the third layer of an amendment + corrigendum stack
      # ("IEC 60335-2-27/AMD2/COR1/FRAGF ED5") is a FRAG fragment, and the
      # old base-class test printed the unparseable "FRAGCF" for it.
      def fragment_notation(id)
        if id.base.is_a?(Identifiers::Corrigendum) &&
            id.fragment_number.match?(/\A\d/)
          "FRAGC"
        else
          "FRAG"
        end
      end

      def render_technical_group(id, _context)
        parts = []
        parts << id.publisher_portion
        parts << " #{id.technical_committee}"
        parts << id.subcommittee if id.subcommittee
        parts.join
      end

      def render_working_document(id, context)
        if id.wp_stage
          # A work-programme registration renders bare, as it is written:
          # "PNW 65-915 ED1", not "IEC/PNW 65-915 ED1". Its number is
          # TC-scoped, not an IEC document number, and prefixing "IEC " would
          # break idempotence — "IEC PNW 65-915 ED1" re-parses as an
          # International Standard, so rendering would not be a fixed point.
          parts = []
          parts << id.wp_stage
          if id.wp_type && !id.wp_type.empty?
            # wp_type is stripped at the construction site (Builder#cast),
            # so the stored value is what renders.
            parts << " #{id.wp_type}"
          end

          if id.number
            num_str = id.number.to_s
            num_str += "-#{id.part}" if id.part && id.part.to_s != ""
            num_str += "-#{id.subpart}" if id.subpart && id.subpart.to_s != ""
            parts << " #{num_str}"
          end

          parts << " #{id.edition.render(context:)}" if id.edition&.number
          return parts.join
        end

        parts = []
        parts << id.technical_committee if id.technical_committee

        # The working document's own number is the inherited `number`
        # (issue #687).
        if id.number
          num_part = id.number.to_s
          num_part += "(#{id.wd_language})" if id.wd_language
          parts << num_part
        end

        parts << id.wd_stage if id.wd_stage

        parts.join("/")
      end

      def render_test_report_form(id, context)
        parts = []
        parts << id.publisher_portion

        if id.cispr_identifier
          cispr_parts = []
          cispr_parts << id.cispr_identifier.publisher.render(context:)

          num_str = id.cispr_identifier.number.to_s
          num_str += "-#{id.cispr_identifier.part}" if id.cispr_identifier.part && id.cispr_identifier.part.to_s != ""
          cispr_parts << num_str

          cispr_str = cispr_parts.join(" ")
          cispr_str += ":#{id.date.render(context:)}" if id.date

          parts << " #{cispr_str}"
        else
          parts << id.number_portion
        end

        parts << id.trf_info.to_s if id.trf_info && !id.trf_info.empty?

        parts.compact.join
      end
    end
  end
end
