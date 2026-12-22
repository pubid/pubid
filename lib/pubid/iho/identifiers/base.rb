# frozen_string_literal: true

module Pubid
  module Iho
    # Base class for all IHO identifiers. Canonical name Pubid::Iho::Identifier;
    # every concrete IHO identifier (Identifiers::*) descends from it.
    #
    # IHO identifiers have the form:
    #   IHO {S|P|M|B|C}-{number}[ {edition}| Vol. N [(issue)]]
    #       [ Sup N][ Part X][ Annex A][ Appendix B[-2]] [(2024)]
    # The S-4 loose-leaf publication adds the spec citation
    #   IHO S-4 [edition] <letter>-<hundreds><seq>[.sub][(variant)]
    # ("IHO S-4 B-401", the long form "S-4 Part B, Section 400" and the
    # bare "B-401" all parse to it; `spec` stores the leaf number, the
    # citation letter rides `part`, the section is a derived reader).
    #
    # Every tail component is a first-class semantic component: a typed
    # attribute, independently addressable, URN-encodable and matchable.
    # The canonical faces order the edition BEFORE the part
    # (`IHO S-100 1.0.0 Part 2`), print the supplement as "Sup" and the
    # appendix as "Appendix" (with the subnumber after a dash), the
    # volume issue parenthesized (`IHO P-1 Vol. 30 (2)`), and the
    # with-year qualifier parenthesized (`IHO S-100 5.0.0 Part 2 (2024)`
    # — the only year face: a periodical year IS a volume).
    class Identifier < ::Pubid::Identifier
      # Parse an IHO identifier string into an identifier object
      # @param identifier [String] The IHO identifier string to parse
      # @return [Pubid::Iho::Identifier] The appropriate identifier object
      # @raise [Pubid::Errors::ParseError] If parsing fails
      def self.parse(identifier)
        unless identifier.is_a?(String)
          raise Pubid::Errors::InvalidInputError,
                Pubid::INPUT_NOT_A_STRING_MESSAGE
        end

        if identifier.length > Pubid::MAX_INPUT_LENGTH
          raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
        end

        identifier = ::Pubid.utf8_input(identifier)

        parsed = Pubid::Parg::Model.bound(:iho, identifier.strip)
        Builder.build(parsed)
      end

      # `number` overrides the generic Components::Code attribute with a plain
      # string (same pattern as the other string components); it holds the IHO
      # document number (e.g. "100", "1/21" until the slash-chain volume
      # parse, "158"). Kept as the generic `number` so the relaton index
      # sorts/binary-searches on it natively via `id.number`.
      attribute :number,     :string
      # The S-158 series-member designator (issue #774; S-158 Ed 1.0.0
      # clause 2.1): S-158 is a framework publication defining a series
      # of separate check specifications — S-158:100 (generic),
      # S-158:1xx (one per S-100 product; :101 ENC, :102 Bathymetric
      # Surface), S-158:98 (interoperability), S-158:128 (catalogue) —
      # each a publication of its own with its own edition stream. The
      # value is the S-100 product number whose checks the member
      # specifies; the colon form `S-158:102` is the primary designator.
      attribute :product, :string
      # The spelling face of the member designator (facets-spelling-only,
      # equality-ignored): the parse records the draft-era part value as
      # written ("S-102", "102") so the render keeps the input's
      # spelling; the canonical colon form renders when this is nil.
      # Deserialization (from_hash) restores no face — equality/URN use
      # the canonical shape.
      attribute :product_face, :string
      attribute :publisher,  :string, default: "IHO"
      # The official IHO edition is the dotted x.y.z (a plain string — the
      # ~16 string-edition flavors precede this). `IHO S-100 1.0.0` is
      # edition-specific, `IHO S-100` edition-non-specific; a year beside an
      # edition is the with-year qualifier, never a year-keyed docidentifier.
      attribute :edition,    :string
      # The with-year qualifier on standards (`(2024)` beside an edition) —
      # the only year component. A periodical year IS a volume: the bare
      # legacy year input ("IHO P-5 2024") binds into `volume`, so this
      # attribute never carries a serial locator.
      attribute :year,       :string
      # Supplement, part, annex, appendix and volume are independently
      # publishable (owner ruling: "this can happen with any independently
      # publishable artifacts"), so each carries an optional edition (+ year
      # qualifier) of its own, mutually exclusive with the base edition
      # context: `IHO P-6 1.0.0 Vol. 2` (within-edition) vs
      # `IHO P-6 Vol. 2 1.0.1` (separately-published). The URN attaches
      # ed- to the node it follows, so one positional slot records both.
      attribute :supplement, :string
      attribute :supplement_edition, :string
      attribute :supplement_year,    :string
      attribute :part, :string
      attribute :part_edition, :string
      attribute :part_year,    :string
      attribute :annex, :string
      attribute :annex_edition, :string
      attribute :annex_year,    :string
      # The appendix is a letter or a number; a subnumbered appendix
      # ("Appendix D-2") keeps the letter in `appendix` and the "2" in
      # `appendix_subnumber` — two independently addressable components,
      # not one string.
      attribute :appendix, :string
      attribute :appendix_subnumber, :string
      attribute :appendix_edition,   :string
      attribute :appendix_year,      :string
      attribute :volume,     :string
      attribute :issue,      :string
      attribute :volume_edition, :string
      attribute :volume_year,    :string
      # The S-4 loose-leaf spec citation (issue #691): `spec` is the leaf
      # number ("401" of B-401), the citation letter rides `part` (the
      # builder folds it in), the dotted sub and the parenthesized
      # variant keep their own components. The SECTION (the hundreds
      # digit) is never stored — a derived reader — and the `00` slot
      # (B-400) IS the section-level citation.
      attribute :spec,         :string
      attribute :spec_sub,     :string
      attribute :spec_variant, :string

      # The member-designator spelling face carries no identity
      # (facets-spelling-only): `S-158 Part S-102 0.2.0` and
      # `S-158:102 0.2.0` are one document, so `==`, `hash`, `eql?` and
      # the subset match skip the face; only the render reads it.
      equality_ignored :product_face

      # Polymorphic type map for lutaml::Model key_value serialization: maps
      # each subclass's polymorphic_name to its class name so `from_hash` can
      # re-instantiate the concrete type from `_type`.
      IHO_TYPE_MAP = {
        "pubid:iho:standard" => "Pubid::Iho::Identifiers::Standard",
        "pubid:iho:publication" => "Pubid::Iho::Identifiers::Publication",
        "pubid:iho:miscellaneous" => "Pubid::Iho::Identifiers::Miscellaneous",
        "pubid:iho:bathymetric" => "Pubid::Iho::Identifiers::Bathymetric",
        "pubid:iho:capacity_building" =>
          "Pubid::Iho::Identifiers::CapacityBuilding",
      }.freeze

      # The polymorphic ROUTE table for {from_hash}: the base derives it from
      # the concrete classes' `polymorphic_name`s; the PRE-RENAME B/C wire
      # names (`bibliographic`/`circular-letter` — the rows were misnomered
      # before the bathy/cb rename) merge in beside them as decode-only
      # aliases (class-valued, the route table's own shape). Stored rows —
      # the relaton-data-iho v2 index, any snapshot crawled before the
      # rename — still carry them; `Pubid.from_hash` routes through this
      # map on the raw hash. Decode-only, never emitted: the emission side
      # writes the renamed `polymorphic_name`. Removable once
      # relaton-data-iho is re-crawled.
      def self.polymorphic_type_map
        store = Pubid::RactorSupport.store(self)
        store[:polymorphic_type_map] ||= super.merge(
          "pubid:iho:bibliographic" => Pubid::Iho::Identifiers::Bathymetric,
          "pubid:iho:circular-letter" =>
            Pubid::Iho::Identifiers::CapacityBuilding,
        )
      end

      # The base Pubid::Identifier no longer auto-maps attributes, so each
      # flavor's top class must declare its own key_value mapping. IHO
      # attributes are plain strings, so they map directly. `publisher` is
      # intentionally omitted: it is always the "IHO" default and is restored
      # on load.
      key_value do
        map "_type",      to: :_type, polymorphic_map: IHO_TYPE_MAP
        map "number",     to: :number
        map "product", to: :product
        map "edition",    to: :edition
        map "year",       to: :year
        map "supplement",         to: :supplement
        map "supplement_edition", to: :supplement_edition
        map "supplement_year",    to: :supplement_year
        map "part",               to: :part
        map "part_edition",       to: :part_edition
        map "part_year",          to: :part_year
        map "annex",              to: :annex
        map "annex_edition",      to: :annex_edition
        map "annex_year",         to: :annex_year
        map "appendix",           to: :appendix
        map "appendix_subnumber", to: :appendix_subnumber
        map "appendix_edition",   to: :appendix_edition
        map "appendix_year",      to: :appendix_year
        map "volume",             to: :volume
        map "volume_edition",     to: :volume_edition
        map "volume_year",        to: :volume_year
        map "issue",              to: :issue
        map "spec",               to: :spec
        map "spec_sub",           to: :spec_sub
        map "spec_variant",       to: :spec_variant
      end

      # from_hash is the shared polymorphic dispatch on Pubid::Identifier.
      # IHO_TYPE_MAP remains the key_value polymorphic_map.

      # The deserialization path applies the same S-158 alias
      # unification the parse path applies (Builder.normalize_checks_alias):
      # a stored row or a legacy URN carrying the draft-era part model
      # (part: "S-102", part_edition: "0.2.0") decodes to the product
      # identity (issue #774), so no construction path yields the
      # two-identity disease of issue #775.
      # The pre-rename B/C wire names decode onto the RENAMED canonical tag:
      # a stored row's `_type` is re-tagged beside the class route
      # ({polymorphic_type_map}), so a decoded legacy row reads and compares
      # as the renamed type (`==` compares `_type`; the relaton index
      # matcher rebuilds both sides through from_hash — a row left carrying
      # `pubid:iho:bibliographic` would never equal a parsed
      # `pubid:iho:bathymetric` query). Pure function; the hash without a
      # legacy `_type` passes through untouched.
      LEGACY_TYPE_RETAG = {
        "pubid:iho:bibliographic" => "pubid:iho:bathymetric",
        "pubid:iho:circular-letter" => "pubid:iho:capacity_building",
      }.freeze

      def self.from_hash(data, options = {})
        super(Builder.normalize_checks_alias(normalize_legacy_type(data)),
              options)
      end

      # Pure function: retags a legacy `_type` (string or symbol key) onto
      # the renamed wire name. Removable once relaton-data-iho is re-crawled.
      def self.normalize_legacy_type(data)
        return data unless data.is_a?(::Hash)

        canonical = LEGACY_TYPE_RETAG[(data["_type"] || data[:_type]).to_s]
        return data unless canonical

        data.dup.tap do |hash|
          hash["_type"] = canonical if hash.key?("_type")
          hash[:_type] = canonical if hash.key?(:_type)
        end
      end

      # The volume/issue and appendix/subnumber pairs are scalar clusters:
      # a reference that omits the finer component must still match a hit
      # that carries one ("P-1 Vol. 30" vs "P-1 Vol. 30 (2)"), so excluding
      # the coarser component nils the finer one with it — the same
      # additive-alias shape the base applies to :year -> :date. A lone
      # scalar :year needs no override here: the base nils a declared :year
      # directly (the additive :year -> :date alias nils whichever name the
      # flavor declares).
      def exclude(*args)
        args = args.dup
        args << :issue if args.include?(:volume)
        args << :appendix_subnumber if args.include?(:appendix)
        # The spec citation is the leaf: a reference that omits the spec
        # nils its sub and variant with it.
        args.push(:spec_sub, :spec_variant) if args.include?(:spec)
        super
      end

      # The citation letter of an S-4 spec (nil unless the identifier IS
      # a spec citation): the part carries the letter, the same way the
      # long form spells it ("Part B" of "B-401").
      def spec_part
        spec && part
      end

      # The section an S-4 spec belongs to: the hundreds digit of the
      # spec number, zero-padded (B-401 -> "400"; B-400 derives its own
      # section). DERIVED, never stored, never emitted — the owner
      # ruling keeps the spec number the leaf.
      def spec_section
        return nil unless spec

        "#{spec[0]}00"
      end

      # True when the spec number is reserved ("NOT CURRENTLY USED") in
      # the edition's S-4 contents (data/iho/s4-reserved-specs.yaml). An
      # edition-less reference is reserved when any seeded edition
      # reserves the number. A reserved citation parses and resolves AS
      # RESERVED, never invalid (issue #691).
      def reserved?
        return false unless spec

        ReservedSpecs.reserved?(edition, part, spec)
      end

      # Render the compact face: the code-adjacent components folded onto
      # the code with separators — the supplement and the part hyphenated
      # (`IHO M-2-2` for `IHO M-2 Sup 2`, `IHO S-5-B` for `IHO S-5 Part B`,
      # `IHO S-100-1` for `IHO S-100 Part 1`) and the volume as the slash
      # chain (`IHO P-5/2024` for `IHO P-5 Vol. 2024`). The canonical
      # render stays expanded; compact is opt-in. The legacy faces (glued
      # lettered bases, Suppl, bare years) parse but are never rendered in
      # any form.
      def render(format: :human, **opts)
        compact = opts.delete(:compact)
        result = super
        # A spec citation's canonical face IS the compact form (the
        # citation is already folded onto the code: "IHO S-4 B-401"), so
        # the compact flag is a no-op for it.
        compact && format == :human && !spec ? compact_face(result) : result
      end

      # The shared mr_string path reads `edition&.number` (the base
      # declares edition as Components::Edition); IHO's edition is a plain
      # string, so the segment is built from it directly.
      def mr_edition
        return nil unless edition

        "ed#{edition}"
      end

      private

      # Fold " Sup N" / " Part X" / " Vol. N" into the code as "-N" /
      # "-X" / "/N", keeping everything else in place (the edition
      # follows the compact code, as in the legacy "S-5A 1.0.2" print
      # order). The issue keeps its parenthesized print.
      def compact_face(rendered)
        result = rendered.sub(/\A#{publisher} #{base_code}(?= |$)/,
                              "#{publisher} #{compact_code}")
        folded_segments.each { |segment| result = result.sub(segment, "") }
        result
      end

      def base_code
        code = +"#{self.class.type[:short]}-#{number}"
        # the S-158 member designator rides the code (the colon form)
        code << ":#{product}" if product
        code
      end

      def compact_code
        code = base_code.dup
        code << "-#{supplement}" if supplement
        code << "-#{part}" if part
        code << "/#{volume}" if volume
        code
      end

      def folded_segments
        [supplement && " Sup #{supplement}",
         part && " Part #{part}",
         volume && " Vol. #{volume}"].compact
      end
    end
  end
end
