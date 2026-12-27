# frozen_string_literal: true

module Pubid
  module Asme
    class Builder
      def build(parsed_hash)
        identifier = Identifiers::Standard.new

        # Handle joint publishers
        if parsed_hash[:joint_publisher]
          identifier.joint_publisher = parsed_hash[:joint_publisher].to_s
          identifier.publisher = parsed_hash[:joint_publisher].to_s
        elsif parsed_hash[:first_publisher]
          # CSA/ASME or API/ASME format
          identifier.first_publisher = parsed_hash[:first_publisher].to_s
          identifier.first_code = parsed_hash[:first_code].to_s
          identifier.second_publisher = parsed_hash[:second_publisher].to_s
          identifier.publisher = "#{parsed_hash[:first_publisher]}/#{parsed_hash[:second_publisher]}"
        else
          # Standard ASME
          identifier.publisher = "ASME"
        end

        # The code is stored as flat index columns on the leaf (see
        # Identifiers::Standard) — `number` is what relaton-index keys on — so
        # the Code built below is unpacked rather than assigned.
        if parsed_hash[:designator] || parsed_hash[:designator_code]
          identifier.number = build_code(parsed_hash).to_s
        elsif parsed_hash[:number]
          # A joint-published reference ("ISO/ASME 14414-2015") parses to a bare
          # `number` with no designator. The designator-only guard above dropped
          # it, so the document number was lost from BOTH the identifier and its
          # rendering: `to_s` was "ISO/ASME-2015". Pre-existing; recovering it
          # is what gives these ids an index key.
          identifier.number = parsed_hash[:number].to_s
        end

        # Set PTC suffix
        if parsed_hash[:ptc_suffix]
          identifier.ptc_suffix = parsed_hash[:ptc_suffix].to_s
        end

        # Set year
        if parsed_hash[:year]
          identifier.year = parsed_hash[:year].to_s
        end

        # Set draft year
        if parsed_hash[:draft_year]
          identifier.draft_year = parsed_hash[:draft_year].to_s
        end

        # Set reaffirmation
        if parsed_hash[:reaffirmation]
          identifier.reaffirmation = "R#{reaffirmation_year(parsed_hash)}"
        end

        # Set language (including lang_suffix from BPVC)
        if parsed_hash[:language]
          identifier.language = parsed_hash[:language].to_s
        elsif parsed_hash[:lang_suffix]
          identifier.language = parsed_hash[:lang_suffix].to_s
        end

        # Set CSA number (for ASME/CSA format). The dual designation prints
        # the CSA member's own year inside its number ("ASME A112.19.1/CSA
        # B45.2-2018", "ASME A17.1/CSA B44-16", "ASME A17.1/CSA B44 HANDBOOK
        # -2022"). That year is the edition year of the pair, so when the ASME
        # side printed none it is lifted into `year`; the CSA number keeps the
        # rest of its printed face.
        if parsed_hash[:csa_number]
          csa_number, csa_year = split_csa_year(parsed_hash[:csa_number].to_s)
          identifier.csa_number = csa_number
          identifier.year ||= csa_year if csa_year
        end

        # Set handbook flag
        if parsed_hash[:handbook]
          identifier.handbook = true
        end

        # The storefront's product qualifier and its supplemental / errata
        # tails (pubid#916): "ASME 10:2025 (Digital)", "ASME B31.1 Addenda
        # (06/08)", "ASME B5.35:1983 (+ Errata)". The qualifier and each
        # tail name a different product of the standard, so they are
        # identity, not spelling.
        identifier.qualifier = parsed_hash[:qualifier].to_s if parsed_hash[:qualifier]
        identifier.addendum = parsed_hash[:addendum].to_s if parsed_hash[:addendum]
        identifier.errata = parsed_hash[:errata].to_s if parsed_hash[:errata]
        split_number_qualifier(identifier) unless identifier.qualifier

        # Set revision note
        if parsed_hash[:revision_note]
          identifier.revision_note = "[#{parsed_hash[:revision_note]}]"
        end

        # Set parenthetical revision
        if parsed_hash[:ref_standard]
          # Extract the type of revision (Revision/Proposed revision)
          ref = parsed_hash[:ref_standard].to_s
          if parsed_hash[:ref_standard].to_s =~ /^(Proposed revision|Revision) of (.+)$/
            identifier.parenthetical_revision = "(#{$1} of #{$2})"
          else
            identifier.parenthetical_revision = "(Revision of #{ref})"
          end
        end

        identifier
      end

      # "NC (CODE CASES)" -> number "NC", qualifier "CODE CASES". The
      # storefront qualifier printed BEFORE the year ("ASME NC (Code
      # Cases)-2021 Supp1") is swallowed by the grammar's number; the
      # canonical identity carries it as `qualifier` ("ASME NC-2021
      # (CODE CASES) Supp1"), which the renderer prints after the year.
      # Splitting here normalizes the spelling in one parse (pubid#955);
      # no attested ASME number carries a parenthesis.
      NUMBER_QUALIFIER = /\A(.+?)\s*\(([^()]+)\)\z/

      private

      def split_number_qualifier(identifier)
        return unless (match = identifier.number.to_s.match(NUMBER_QUALIFIER))

        identifier.number = match[1]
        identifier.qualifier = match[2]
      end

      # "B45.2-2018" -> ["B45.2", "2018"]; "B44-16" -> ["B44", "16"];
      # "B45.15-11:2011" -> ["B45.15-11", "2011"]; a designation with no year
      # at all comes back unchanged.
      def split_csa_year(number)
        match = number.match(/\A(.*?)\s*[-:]\s*(\d{4}|\d{2})\z/)
        return [number, nil] unless match

        [match[1], match[2]]
      end

      def reaffirmation_year(parsed_hash)
        value = parsed_hash[:reaffirmation]
        value = value[:year] if value.is_a?(Hash)
        value.to_s
      end

      def build_code(parsed_hash)
        # Handle BPVC subdivision — the composite designator arrives under
        # :designator_code ((raw) wrapper); :designator is the plain
        # (string) form, so the composite cannot collide with it.
        if parsed_hash[:designator_code].is_a?(Hash) && parsed_hash[:designator_code][:bpvc_code]
          bpvc_data = parsed_hash[:designator_code][:bpvc_code]

          # Build BPVC designator string
          designator_str = "BPVC"

          if bpvc_data[:special]
            # The binder product, with or without the BIND word the
            # catalogue prints after it (pubid#947): the captured face IS
            # the designation.
            designator_str = "BPVC#{bpvc_data[:special]}"
          elsif bpvc_data[:subdivision] && bpvc_data[:subdivision][:ssc_code]
            # BPVC.SSC.XI.II.V.IX pattern. The sections sit under `ssc_code`;
            # reading them one level up rendered every SSC id as "BPVC.SSC.".
            # A bare "BPVC.SSC." (the catalogue's series identity) parses
            # with no inner capture, so `ssc_code` is the matched Slice.
            ssc_code = bpvc_data[:subdivision][:ssc_code]
            sections = ssc_code.is_a?(Hash) ? ssc_code[:ssc_sections] : nil
            designator_str =
              if sections.nil? || sections.to_s.empty?
                "BPVC.SSC."
              else
                "BPVC.SSC.#{sections}"
              end
          elsif bpvc_data[:subdivision] && bpvc_data[:subdivision][:case_code]
            # BPVC.CC.BPV or BPVC.CC.NC.XI - extract from subdivision hash
            cc = bpvc_data[:subdivision][:case_code].to_s
            case_sub = bpvc_data[:subdivision][:case_sub]&.to_s

            designator_str = case_sub && !case_sub.empty? ? "BPVC.CC.#{cc}.#{case_sub}" : "BPVC.CC.#{cc}"
          elsif bpvc_data[:case_code]
            # Dash notation: BPVC-CC-BPV. Keep the dashes: the ASME catalogue
            # lists BPVC-CC-BPV and BPVC.CC.BPV as two separate documents.
            cc = bpvc_data[:case_code].to_s
            designator_str = "BPVC-CC-#{cc}"
          elsif bpvc_data[:subdivision]
            # Standard subdivision
            section = bpvc_data[:subdivision][:section].to_s
            subsection = bpvc_data[:subdivision][:subsection].to_s
            sub_subsection = bpvc_data[:subdivision][:sub_subsection].to_s
            lang_suffix = bpvc_data[:subdivision][:lang_suffix].to_s

            parts = [section, subsection, sub_subsection].reject do |p|
              p.nil? || p.empty?
            end
            designator_str = "BPVC.#{parts.join('.')}"
            designator_str += "_#{lang_suffix}" if !lang_suffix.empty?
          else
            # Fallback (shouldn't reach here)
            designator_str = "BPVC"
          end
          number_str = ""

          return Components::Code.new(designator: designator_str,
                                      number: number_str)
        end

        # For joint published, handle special cases
        designator_str = parsed_hash[:designator].to_s

        # Normalize "V V" to "V&V"
        designator_str = "V&V" if designator_str == "V V"

        # The code-case binders and the PVHO programme print their
        # designator in either case ("ASME NUC CODE CASES:2019" / "ASME NUC
        # Code Cases:2019", "ASME PVHO-1:2007" / "ASME PvHO-1:2007"). One
        # canonical spelling keeps the two faces of one document one record —
        # and one filename.
        designator_str = designator_str.upcase if designator_str.casecmp("PvHO").zero?
        designator_str = designator_str.upcase if designator_str =~ /code cases/i

        # Existing code for non-BPVC designators
        code = Components::Code.new
        code.designator = designator_str
        code.number = parsed_hash[:number].to_s if parsed_hash[:number]
        code
      end
    end
  end
end

Pubid::Asme::Builder.prepend(Pubid::Builder::AllPartsWrap)
