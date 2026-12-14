# frozen_string_literal: true

module Pubid
  module Evs
    # URNs mirror the CEN adoption namespace with the national-body prefix:
    #
    #   "EVS-EN 18216:2026"            → urn:evs:en:18216:2026
    #   "EVS-EN ISO 14001:2026"        → urn:evs:en:iso:14001:2026
    #   "EVS-EN ISO/IEC 27017:2026"    → urn:evs:en:iso-iec:27017:2026
    #   "EVS-EN ISO 9001:2015/A1:2024" → urn:evs:en:iso:9001:2015:amd:1:2024
    #   "EVS-ISO 9001:2015"            → urn:evs:iso:9001:2015
    #   "EVS-ISO/IEC 20000-1:2013"     → urn:evs:iso-iec:20000-1:2013
    #   "EVS-IEC 62368-1:2020"         → urn:evs:iec:62368-1:2020
    #   "EVS-ISO 28000:2022+A1:2024"   → urn:evs:iso:28000:2022:plus:amd:1:2024
    #   "EVS 921:2019"                 → urn:evs:921:2019
    #   "EVS 1991-4:2003"              → urn:evs:1991-4:2003
    #   "EVS-TS 1:2019"                → urn:evs:ts:1:2019
    #   "EVS-ETS 300 049-1 ed.1:1994"  → urn:evs:ets:300 049-1:ed:1:1994
    #   "EVS-EN ISP 10607-1:1999"      → urn:evs:en-isp:10607-1:1999
    #
    # Generation delegates to the adopted CEN identifier's URN and swaps the
    # `urn:cen:` namespace for `urn:evs:`, so the two stay consistent by
    # construction; the ISO/IEC and plain shapes compose from their captures.
    class UrnGenerator < Pubid::UrnGenerator::Base
      CEN_NAMESPACE = "urn:cen:"
      EVS_NAMESPACE = "urn:evs:"

      def generate
        segments = +""
        segments << "pr:" if identifier.draft_prefix

        segments << if identifier.is_a?(Identifiers::NationalAdoption)
                      adopted_urn = identifier.base.to_urn
                      unless adopted_urn.start_with?(CEN_NAMESPACE)
                        raise Errors::ParseError,
                              "expected adopted CEN URN, got #{adopted_urn.inspect}"
                      end
                      adopted_urn.delete_prefix(CEN_NAMESPACE)
                    else
                      body = +""
                      if identifier.is_a?(Identifiers::InternationalAdoption)
                        # The joint org takes the CEN copublisher spelling
                        # ("iso-iec", cen_cenelec/urn_generator.rb), so the
                        # direct adoption of an ISO/IEC text keys where the
                        # EN adoption of the same text does; the "EN ISP"
                        # prefix joins the same way.
                        body << "#{identifier.intl_org.downcase.tr('/ ', '--')}:"
                        body << identifier.number.to_s
                        body << "-#{identifier.part}" if identifier.part
                        # The ETSI ordinal of the ETS face ("ed.1") is
                        # identity — "EVS-ETS 300 001 ed.1:2006" and its
                        # ed.2 are different documents — so it keys too.
                        body << ":ed:#{identifier.edition.value}" if identifier.edition
                      else
                        body << "#{identifier.evs_type.downcase}:" if identifier.evs_type
                        body << identifier.number.to_s
                        body << "-#{identifier.part}" if identifier.part
                      end
                      body << ":#{identifier.year}" if identifier.year
                      body
                    end

        identifier.supplements.each do |supplement|
          segments << supplement_segments(supplement)
        end
        segments << ":#{identifier.language}" if identifier.language

        "#{EVS_NAMESPACE}#{segments}"
      end

      private

      # The segments one supplement adds, in the urn's own vocabulary: the
      # consolidation marker ("+A1" is "plus:amd:1"; the slash and space
      # spellings carry no marker), the column word, the ordinal and the
      # date. The list walks in printed order, so a chain reads as it prints.
      # A kind outside the three families (the IS face) carries its own
      # printed word rather than an amd/cor column it does not belong to.
      def supplement_segments(supplement)
        segments = +""
        if supplement.national_annex?
          segments << ":na"
        else
          segments << ":plus" if supplement.separator == "+"
          if supplement.corrigendum?
            segments << ":cor"
          elsif supplement.amendment?
            segments << ":amd"
          else
            segments << ":#{supplement.kind.downcase}"
          end
          segments << ":#{supplement.number}" if supplement.number
        end
        segments << ":#{supplement.year}" if supplement.year
        segments
      end
    end
  end
end
