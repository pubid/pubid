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
              part: extract(intl[:part]),
              year: extract(intl[:year]),
              **shared(data),
            )
          else
            plain = data[:plain]
            Identifiers::EstonianStandard.new(
              number: extract(plain[:number]),
              year: extract(plain[:year]),
              evs_type: extract(plain[:evs_type]),
              **shared(data),
            )
          end

        attach_supplements(identifier, data)
      end

      private

      def shared(data)
        {
          separator: extract(data[:evs_separator]) || "-",
          draft_prefix: data[:draft_prefix] ? true : false,
          language: extract(data[:language]),
        }
      end

      def attach_supplements(identifier, data)
        identifier.supplements = Array(data[:supplements]).map do |entry|
          build_supplement(entry)
        end
        identifier
      end

      # One item of the run. The grammar binds every item as
      # `{supplement: {<wrapper> => {…}}}`, where the wrapper names the face
      # the item was read with: `evs_amd` (the AMD and A spellings), `evs_cor`
      # (the COR and AC spellings) or `na`.
      def build_supplement(entry)
        item = entry.is_a?(Hash) && entry[:supplement] ? entry[:supplement] : entry

        if (amd = item[:evs_amd])
          Supplement.new(
            separator: supplement_separator(amd),
            kind: extract(amd[:amd_kind]),
            number: extract(amd[:amd_number]),
            year: extract(amd[:amd_year]),
          )
        elsif (cor = item[:evs_cor])
          Supplement.new(
            separator: supplement_separator(cor),
            kind: extract(cor[:cor_kind]),
            number: extract(cor[:cor_number]),
            year: extract(cor[:cor_year]),
          )
        else
          na = item[:na]
          Supplement.new(
            separator: supplement_separator(na),
            kind: Supplement::NATIONAL_ANNEX_KIND,
            year: extract(na[:na_year]),
          )
        end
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
