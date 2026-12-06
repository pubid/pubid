# frozen_string_literal: true

module Pubid
  module Evs
    # Parses `urn:evs:…` URNs back into identifiers, following the same
    # pattern as Pubid::CenCenelec::UrnParser: reassemble the identifier's
    # human text and delegate to the real grammar so every structural check
    # happens in parsers, not in this class.
    #
    #   urn:evs:en:18216:2026                → EVS-EN 18216:2026
    #   urn:evs:en:iso:14001:2026            → EVS-EN ISO 14001:2026
    #   urn:evs:en:iso-iec:27017:2026        → EVS-EN ISO/IEC 27017:2026
    #   urn:evs:en:iso:9001:2015:amd:1:2024  → EVS-EN ISO 9001:2015/A1:2024
    #   urn:evs:iso:9001:2015                → EVS-ISO 9001:2015
    #   urn:evs:iso-iec:20000-1:2013         → EVS-ISO/IEC 20000-1:2013
    #   urn:evs:iso:28000:2022:plus:amd:1:2024 → EVS-ISO 28000:2022+A1:2024
    #   urn:evs:921:2019                     → EVS 921:2019
    #   urn:evs:ts:1:2019                    → EVS-TS 1:2019
    #   urn:evs:pr:en:100:2026               → prEVS-EN 100:2026
    #   urn:evs:en:1993-1-1:2005:na:2010:et  → EVS-EN 1993-1-1:2005+NA:2010 et
    #   urn:evs:hd:120:sheet:1:2003          → EVS-HD 120 S1:2003
    #   urn:evs:807:2016:plus:amd:1:plus:amd:2:2022 → EVS 807:2016+A1+A2:2022
    class UrnParser < Pubid::UrnParser::Base
      ORGS = {
        "iso" => "ISO",
        "iso-iec" => "ISO/IEC",
        "iec" => "IEC",
        "cispr" => "CISPR",
      }.freeze

      TYPES = { "ts" => "TS", "tr" => "TR" }.freeze

      # The CEN deliverable tokens the adopted branch reads as the
      # designation itself ("urn:evs:hd:120:sheet:1:2003" is EVS-HD 120
      # S1:2003), as cen_cenelec's own URN writes them.
      CEN_PUBLISHERS = {
        "en" => "EN", "hd" => "HD", "cwa" => "CWA",
        "cr" => "CR", "es" => "ES", "env" => "ENV",
      }.freeze

      # UrnGenerator emits "urn:evs:" (national-body namespace).
      def flavor_name
        "evs"
      end

      def parse_urn(urn)
        parts = split_parts(strip_namespace(urn))

        draft = parts.first == "pr"
        parts.shift if draft

        # The trailing language code peels before the body dispatch — it is
        # EVS-level, never a cen segment.
        language = parts.last&.match?(/\A(et-en|et|en)\z/) && parts.length > 1 ? parts.pop : nil

        head = parts.shift
        text = +"EVS"

        case head
        when *CEN_PUBLISHERS.keys
          # the adopted CEN identifier:
          # "<pub> [org] number[ S<sheet>][:year] [supplements]"
          text << "-#{CEN_PUBLISHERS.fetch(head)}"
          org_parts = []
          org_parts << parts.shift while ORGS.key?(parts.first)
          if org_parts.any?
            org = ORGS.fetch(org_parts.join("-")) do
              raise Errors::ParseError, "unknown adopted org in #{urn.inspect}"
            end
            text << " #{org}"
          end
          number = parts.shift
          raise Errors::ParseError, "missing number in #{urn.inspect}" unless number

          text << " #{number}"
          if parts.first == "sheet"
            parts.shift
            sheet = parts.shift
            raise Errors::ParseError, "missing sheet ordinal in #{urn.inspect}" unless sheet

            text << " S#{sheet}"
          end
          year = parts.shift if parts.first&.match?(/\A\d{4}\z/)
          text << ":#{year}" if year
          text << supplement_faces(parts, urn)
        when "ts", "tr"
          number = parts.shift
          year = parts.shift if parts.first&.match?(/\A\d{4}\z/)
          text << "-#{TYPES.fetch(head)} #{number}"
          text << ":#{year}" if year
          text << supplement_faces(parts, urn)
        when "iso", "iso-iec", "iec", "cispr"
          # a direct ISO/IEC adoption: "iso:9001[:part]:year[:supplements]"
          org = ORGS.fetch(head)
          number = parts.shift
          part = parts.shift if parts.first&.match?(/\A\d+\z/) && !parts.first&.match?(/\A\d{4}\z/) && parts.length > 1
          year = parts.shift if parts.first&.match?(/\A\d{4}\z/)
          text << "-#{org} #{number}"
          text << "-#{part}" if part
          text << ":#{year}" if year
          # the EVS-level amendment and corrigendum the adoption carries
          # itself — the same urn segments the adopted CEN spine emits
          text << supplement_faces(parts, urn)
        when /\A\d/
          # a plain Estonian standard, which carries chains of its own
          # ("EVS 807:2016+A1+A2:2022")
          number = head
          year = parts.shift if parts.first&.match?(/\A\d{4}\z/)
          text << " #{number}"
          text << ":#{year}" if year
          text << supplement_faces(parts, urn)
        else
          raise Errors::ParseError, "unsupported shape in #{urn.inspect}"
        end

        raise Errors::ParseError, "trailing segments in #{urn.inspect}" unless parts.empty?

        text << " #{language}" if language

        built = Pubid::Evs.parse(text)
        built.draft_prefix = draft
        built
      end

      private

      # The supplement segments of a run, as the printed faces and in the
      # order they appear: "plus" is the consolidation marker ("+A1", its
      # absence "/A1") — cen_cenelec/urn_generator.rb's supplement_segments
      # for the adopted CEN spine, UrnGenerator above for the EVS-level
      # supplements. The urn carries the CEN-style "A"/"AC" face only, so the
      # AMD/COR spellings come back reshaped, and "na" (the national annex)
      # is read in place, because the list interleaves it among amendments.
      def supplement_faces(parts, urn)
        faces = +""
        while %w[plus slash amd cor frag na].include?(parts.first)
          if parts.first == "na"
            parts.shift
            year = parts.first&.match?(/\A\d{4}\z/) ? parts.shift : nil
            faces << "+NA"
            faces << ":#{year}" if year
            next
          end

          if %w[plus slash].include?(parts.first)
            sep = parts.shift == "plus" ? "+" : "/"
            kind = parts.shift
          else
            sep = "/"
            kind = parts.shift
          end
          num = parts.first&.match?(/\A\d{1,3}\z/) ? parts.shift : nil
          yr = parts.first&.match?(/\A\d{4}\z/) ? parts.shift : nil
          faces << case kind
                   when "amd" then "#{sep}A#{num}#{":#{yr}" if yr}"
                   when "cor" then "#{sep}AC#{num}#{":#{yr}" if yr}"
                   else " FRAG#{num}"
                   end
        end
        faces
      end

    end
  end
end
