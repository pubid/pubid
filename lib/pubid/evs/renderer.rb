# frozen_string_literal: true

module Pubid
  module Evs
    # Human-readable renderer for EVS identifiers.
    #
    #   "EVS-EN 18216:2026"
    #   "EVS-EN ISO 9001:2015/A1:2024"
    #   "EVS-ISO 9001:2015"
    #   "EVS-ISO/IEC 20000-1:2013"
    #   "EVS-ISO 28000:2022+A1:2024"
    #   "EVS-IEC 62368-1:2020"
    #   "EVS 921:2019"
    #   "EVS-TS 1:2019"
    #   "prEVS-EN 100:2026"
    #   "EVS-EN 1993-1-1:2005+NA:2010 et"
    class Renderer < ::Pubid::Renderers::Base
      def render(context: nil, **_opts)
        result = +""
        result << "pr" if @id.draft_prefix
        result << "EVS#{@id.separator}"
        result << body
        # The supplement list prints in captured order — the order is the
        # designation ("+A1+NA+A2:2021" is not "+NA+A1+A2:2021").
        @id.supplements.each { |supplement| result << supplement.to_s }
        result << " #{@id.language}" if @id.language
        result
      end

      private

      # The adopted CEN identifier renders with its own "EN …" prefix; the
      # ISO/IEC and plain shapes compose from their captures.
      def body
        case @id
        when Pubid::Evs::Identifiers::NationalAdoption
          @id.base.to_s
        when Pubid::Evs::Identifiers::InternationalAdoption
          org = "#{@id.intl_org} #{@id.number}"
          org << "-#{@id.part}" if @id.part
          # "EVS-ISO 1928-MOD:2021" — the modified-adoption marker.
          org << "-MOD" if @id.modification
          # The ETSI ordinal of the ETS face ("EVS-ETS 300 049-1 ed.1:1994")
          # prints before the year; the word is the face's own.
          org << " ed.#{@id.edition.value}" if @id.edition
          org << ":#{@id.year}" if @id.year
          org
        when Pubid::Evs::Identifiers::Guidelines
          # "EVS 18001 Rakendusjuhised" — number + the printed word.
          "#{@id.number} #{@id.evs_word}"
        else
          plain = +""
          plain << "#{@id.evs_type} " if @id.evs_type
          plain << @id.number.to_s
          plain << "-#{@id.part}" if @id.part
          plain << ":#{@id.year}" if @id.year
          plain
        end
      end
    end
  end
end
