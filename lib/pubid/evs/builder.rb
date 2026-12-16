# frozen_string_literal: true

module Pubid
  module Evs
    # Builds an EVS identifier from the composed parse tree. The structured
    # :adopted subtree (produced by the embedded CEN grammar) goes straight
    # to the CEN/CENELEC builder as data — no string re-serialization
    # anywhere; the ISO/IEC and plain-Estonian shapes carry their captures
    # directly.
    class Builder < Pubid::Builder::Base
      def self.build(parsed_data)
        new.build(parsed_data)
      end

      def build(data)
        data = flatten_array(data) if data.is_a?(Array)

        guard_separator!(data)

        identifier =
          if data[:adopted]
            adopted_data = data[:adopted]
            # The adopted TS face carries no TS marker ("EVS-EN
            # 16798-1:2019"; pubid ruling 2026-10-13) — the TS-ness of an
            # EN adoption is metadata, not identity, so the type capture
            # strips before the CEN builder routes on it.
            if adopted_data[:type].to_s == "TS" && adopted_data[:publisher].to_s == "EN"
              adopted_data = adopted_data.reject { |k, _| k == :type }
            end
            Identifiers::NationalAdoption.new(
              base: Pubid::CenCenelec::Builder.build(adopted_data),
              **shared(data),
            )
          elsif data[:intl]
            intl = data[:intl]
            Identifiers::InternationalAdoption.new(
              intl_org: extract(intl[:intl_org]),
              number: extract(intl[:number]),
              # The IEV paragraph part prints in parentheses
              # ("EVS-IEC 60050(161):2000"), the printed face of the
              # IEC 60050-161 number: the part is the ordinal alone.
              part: extract(intl[:part]) || extract(intl[:part_paren]),
              year: extract(intl[:year]),
              # "EVS-ISO 1928-MOD:2021": the modified-adoption marker.
              modification: !extract(intl[:mod_mark]).nil?,
              **shared(data),
            )
          elsif data[:ets]
            build_ets(data[:ets], **shared(data))
          elsif data[:isp]
            build_isp(data[:isp], **shared(data))
          else
            plain = data[:plain]
            if extract(plain[:evs_word])
              # "EVS 18001 Rakendusjuhised" — the Estonian word-designated
              # companion publication (Guidelines for Implementation).
              Identifiers::Guidelines.new(
                number: extract(plain[:number]),
                evs_word: extract(plain[:evs_word]),
                **shared(data),
              )
            else
              Identifiers::EstonianStandard.new(
                number: extract(plain[:number]),
                part: extract(plain[:part]),
                year: extract(plain[:year]),
                evs_type: extract(plain[:evs_type]),
                **shared(data),
              )
            end
          end

        attach_supplements(identifier, data)
      end

      private

      # "EVS-ETS 300 049-1 ed.1:1994" — the EVS adoption of an ETSI European
      # Telecommunication Standard (relaton-data-evs#5). The face is the
      # grammar's own (the ETSI ordinal "ed.<n>" is neither the CEN " V" nor
      # the ETSI flavor's date-stamped form), and it lands on the direct
      # adoption the way an "EVS-ISO" row does: org token, number, part
      # chain, year — with the ordinal in the edition slot the shared base
      # declares and a designation-internal amendment ("/A1" in front of the
      # edition, "EVS-ETS 300 135/A1 ed.1:2006") in the supplements list.
      def build_ets(ets, **shared)
        Identifiers::InternationalAdoption.new(
          intl_org: extract(ets[:ets_kind]) || "ETS",
          number: extract(ets[:number])&.to_s,
          part: extract(ets[:part])&.to_s,
          year: extract(ets[:year])&.to_s,
          edition: build_edition(ets[:edition]),
          **shared,
        )
      end

      # "EVS-EN ISP 10607-1:1999" — the EVS adoption of a European Standard
      # that itself adopts an ISO/IEC International Standardized Profile.
      # The CEN spine has no ISP publisher, so the face lands on the direct
      # adoption with the printed prefix as its org token — the intlorg-
      # atom of the pubid-scheme URN is the documented home for an adoption
      # whose base organization pubid does not model as a nested identifier.
      def build_isp(isp, **shared)
        Identifiers::InternationalAdoption.new(
          intl_org: "EN ISP",
          number: extract(isp[:number])&.to_s,
          part: extract(isp[:part])&.to_s,
          year: extract(isp[:year])&.to_s,
          **shared,
        )
      end

      # The ETSI ordinal ("ed.1") in the edition slot the shared
      # ::Pubid::Identifier declares; the "ed." word is the renderer's, the
      # ordinal is the value's.
      def build_edition(raw)
        ordinal = extract(raw)&.to_s
        return unless ordinal

        Pubid::Components::Edition.new(number: ordinal)
      end

      def shared(data)
        {
          separator: extract(data[:evs_separator]) || "-",
          draft_prefix: data[:draft_prefix] ? true : false,
          language: extract(data[:language]),
        }
      end

      def attach_supplements(identifier, data)
        run = Array(data[:supplements]).map do |entry|
          build_supplement(entry)
        end
        # An amendment printed inside the ETS designation ("EVS-ETS
        # 300 135/A1 ed.1:2006") precedes everything the run carries, so it
        # opens the list.
        if data[:ets].is_a?(Hash) && data[:ets][:evs_amd]
          run = [build_amendment_supplement(data[:ets][:evs_amd])] + run
        end
        identifier.supplements = run
        identifier
      end

      # One item of the run. The grammar binds every item as
      # `{supplement: {<wrapper> => {…}}}`, where the wrapper names the face
      # the item was read with: `evs_amd` (the AMD and A spellings), `evs_cor`
      # (the COR and AC spellings), `is` (the IS face) or `na`.
      def build_supplement(entry)
        item = entry.is_a?(Hash) && entry[:supplement] ? entry[:supplement] : entry

        if (amd = item[:evs_amd])
          build_amendment_supplement(amd)
        elsif (cor = item[:evs_cor])
          Supplement.new(
            separator: supplement_separator(cor),
            kind: extract(cor[:cor_kind]),
            number: extract(cor[:cor_number])&.to_s,
            year: extract(cor[:cor_year])&.to_s,
          )
        elsif (is = item[:is])
          # "/IS1:2009" — the IS face ("EVS-EN 50131-1:2006/IS1:2009"). The
          # shop presents it as a corrigendum to the base standard, but the
          # printed word is neither COR nor AC, so the kind is the word
          # itself and renders as captured.
          Supplement.new(
            separator: supplement_separator(is),
            kind: Supplement::IS_KIND,
            number: extract(is[:is_number])&.to_s,
            year: extract(is[:is_year])&.to_s,
          )
        else
          na = item[:na]
          Supplement.new(
            separator: supplement_separator(na),
            kind: Supplement::NATIONAL_ANNEX_KIND,
            year: extract(na[:na_year])&.to_s,
          )
        end
      end

      # The amendment words of the list and of the ETS face: the "A" of the
      # CEN-style face and the "AMD" of the EVS spelling, which alone takes
      # the space separator.
      def build_amendment_supplement(amd)
        Supplement.new(
          separator: supplement_separator(amd),
          kind: extract(amd[:amd_kind]),
          number: extract(amd[:amd_number])&.to_s,
          year: extract(amd[:amd_year])&.to_s,
        )
      end

      # The "/" separator is the printed face of the typed plain standard
      # ("EVS/TS 1:2025", the form the EVS shop prints today). The grammar
      # reads it in front of every branch because it models the printed
      # surface; the model states where it belongs, as CEN states that "EN
      # cannot be TR".
      def guard_separator!(data)
        return unless data[:evs_separator].to_s == "/"
        return if data[:plain] && data[:plain][:evs_type]

        raise Pubid::Errors::ParseError,
              "the \"/\" separator belongs to the typed plain standard " \
              "(\"EVS/TS 1:2025\"): an adoption prints with its dash"
      end

      def supplement_separator(supp)
        %i[supp_plus supp_slash supp_space]
          .map { |k| extract(supp[k]) }.compact.first
      end

      def extract(value)
        value.is_a?(Hash) ? value[:value] : value
      end
    end
  end
end

Pubid::Evs::Builder.prepend(Pubid::Builder::AllPartsWrap)
