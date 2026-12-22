# frozen_string_literal: true

module Pubid
  module Iho
    # Human-readable renderer for IHO identifiers.
    #
    # Canonical faces (owner rulings, 2026-11-03):
    #   "IHO S-100"                     undated (edition-non-specific)
    #   "IHO S-100 1.0.0"               dated (edition-specific)
    #   "IHO S-100 5.0.0 Part 2"        edition BEFORE the part
    #   "IHO S-98 1.0.0 Part A Annex B"
    #   "IHO S-122 1.0.0 Appendix D-2"  canonical Appendix, subnumber
    #                                   joined by a dash
    #   "IHO M-2 Sup 1"                 canonical Sup (Suppl is an input
    #                                   alias)
    #   "IHO P-1 Vol. 30 (2)"           volume-keyed series (P-1, P-6)
    #   "IHO P-5 Vol. 2024"             the yearbook year IS a volume
    #   "IHO S-100 5.0.0 Part 2 (2024)" the with-year qualifier: a year
    #                                   beside an edition is the date
    #                                   qualifier on standards,
    #                                   parenthesized — the only year face
    #   "IHO S-4 B-401"                 the S-4 spec citation (the long
    #                                   form "S-4 Part B, Section 400"
    #                                   parses to the same identity and
    #                                   renders compact: the citation
    #                                   replaces the Part face; the
    #                                   section is derivable, never
    #                                   printed)
    #
    # The renderer is registered as the `:human` format in the IHO format
    # registry and invoked via `render(format: :human)`; the compact face
    # (`IHO S-100-1 5.0.0`, `IHO M-2-2`, `IHO P-5/2024`) is the opt-in
    # `compact: true` flag, and `with_publisher: false` drops the leading
    # publisher as everywhere else. The legacy faces (glued lettered
    # bases, Suppl, bare years) parse but are never rendered.
    class Renderer < ::Pubid::Renderers::Base
      # The canonical component faces in print order: edition BEFORE the
      # part; each independently-publishable component carries its own
      # edition (+ parenthesized year) right after it; the appendix joins
      # its subnumber; the issue rides parenthesized after its volume;
      # the base year prints only as the parenthesized with-year
      # qualifier. The S-4 spec citation face (" B-401") sits where the
      # Part face sits — it REPLACES the Part face when a spec is
      # present (the citation letter is the part), printing
      # "<letter>-<number>" with the dotted sub and the parenthesized
      # variant folded on.
      FACES = Pubid::RactorSupport.shareable_value([
        [:edition, " %s"],
        [:supplement, " Sup %s"], [:supplement_edition, " %s"],
        [:supplement_year, " (%s)"],
        [:part, " Part %s"], [:part_edition, " %s"], [:part_year, " (%s)"],
        [:spec, " %s"],
        [:annex, " Annex %s"], [:annex_edition, " %s"], [:annex_year, " (%s)"],
        [:appendix, " Appendix %s"], [:appendix_subnumber, "-%s"],
        [:appendix_edition, " %s"], [:appendix_year, " (%s)"],
        [:volume, " Vol. %s"], [:issue, " (%s)"],
        [:volume_edition, " %s"], [:volume_year, " (%s)"],
        [:year, " (%s)"]
      ].freeze)

      def render(context: nil, **opts)
        id = @id
        rendered = +"#{id.publisher} #{id.class.type[:short]}-#{id.number}"
        # The S-158 member designator (issue #774): the canonical face
        # is the official colon designator (`S-158:102`). The draft-era
        # part-face spelling keeps its own face (` Part S-102`) through
        # the part slot below — facets-spelling-only: the render keeps
        # the input's spelling, equality/URN use the canonical shape.
        rendered << ":#{id.product}" if id.product && !id.product_face
        FACES.each do |component, face|
          value = face_value(id, component)
          rendered << (face % value) if value
        end
        rendered
      end

      private

      # nil = the face does not print. The citation face replaces the
      # Part face (same containment slot: the citation letter IS the
      # part), and it prints only on a spec citation. The S-158
      # member's draft-era part face (`product_face`, the part value
      # as written) takes the Part slot the same way.
      def face_value(id, component)
        if component == :spec
          return nil unless id.spec

          return spec_citation(id)
        end
        return nil if component == :part && id.spec
        return id.product_face if component == :part && id.product_face

        id.public_send(component)
      end

      # "B-401", "B-122.1", "B-521(I)", "B-351.1(I)" — the citation the
      # S-4 contents and cross-references print.
      def spec_citation(id)
        citation = "#{id.part}-#{id.spec}"
        citation << ".#{id.spec_sub}" if id.spec_sub
        citation << "(#{id.spec_variant})" if id.spec_variant
        citation
      end
    end
  end
end
