# frozen_string_literal: true

require "lutaml/model"

module Pubid
  module Components
    # One typed edge of the document graph (issue #806).
    #
    # The relation faces the parsers already capture — "Supersedes X",
    # "Revision of X", "Amendment to X (as amended by Y…)", the IEEE
    # reaffirmation/redesignation faces, the consolidated +AMD+COR chains —
    # become first-class edges on the identifier under the additive wire key
    # `relations`:
    #
    #   Pubid::Ieee.parse("IEEE Std 16-1955 (Supersedes C48-1931)").relations
    #   # => [#<Components::Relation type: "supersedes", targets: [C48-1931]>]
    #
    # The edge type is the canonical verb for the faces issue #806 names —
    # `supersedes`, `amends`, `consolidates`, `revises` — and the attested
    # type string of {Relationship} for every other face (the reaffirmation
    # and redesignation faces among them). FACE_TYPES is the whole mapping;
    # nothing outside these two sources is a valid type.
    #
    # A target-less edge is not a graph statement, so +targets+ is required;
    # a face the parser captured without its related identifiers yields no
    # edge (Derivation below, and this is what keeps an old index row that
    # stores only `relationship_type` re-serializing byte-identically).
    #
    # == Derivation
    #
    # Edges are derived once, at construction, from the relation-bearing
    # attributes the identifier already stores (Identifier.derive_relations);
    # the wire carries them because `relations` is a declared attribute, so
    # `from_hash(to_hash)` restores them verbatim. Equality skips `relations`
    # (`equality_ignored`): a parsed face and a stored row that keeps only
    # the face's type must stay one document to a search — the same rule as
    # every spelling-only value. Assert the edges themselves, not `==`, when
    # a spec needs them to round-trip.
    class Relation < Lutaml::Model::Serializable
      include ::Pubid::SubsetMatch

      # The canonical verbs of issue #806.
      SUPERSEDES = "supersedes"
      AMENDS = "amends"
      CONSOLIDATES = "consolidates"
      REVISES = "revises"

      # Attested face type => edge type. Only these three faces rename:
      # "Supersedes X" already speaks the verb; "Revision of X" and
      # "Amendment to X" map to `revises` and `amends`. Every other face
      # (reaffirmation_of, redesignation_of, corrigendum_to, the draft
      # variants …) keeps its attested {Relationship} type verbatim.
      FACE_TYPES = {
        ::Pubid::Components::Relationship::SUPERSEDES => SUPERSEDES,
        ::Pubid::Components::Relationship::REVISION_OF => REVISES,
        ::Pubid::Components::Relationship::AMENDMENT_TO => AMENDS,
      }.freeze

      # The edge vocabulary: the four canonical verbs plus every attested
      # {Relationship} type a face can name.
      VALID_TYPES =
        ([CONSOLIDATES] + FACE_TYPES.values +
          ::Pubid::Components::Relationship::VALID_TYPES).uniq.freeze

      TYPE_NAME = /\A[a-z][a-z0-9_]*\z/

      # `initialize_empty` keeps the two construction paths in agreement
      # (parse derives `[]`, a wire without the key restores `[]`); lutaml
      # still omits an empty collection from the serialization.
      # `polymorphic` routes each element through the root dispatcher, the
      # shape every pubid collection of identifiers uses (a target carries
      # its own `_type`).
      attribute :type, :string
      attribute :targets, ::Pubid::Identifier,
                collection: true, initialize_empty: true, polymorphic: true
      attribute :intermediate_amendments, ::Pubid::Identifier,
                collection: true, initialize_empty: true, polymorphic: true
      attribute :approved_amendments_flag, :boolean

      def initialize(**args)
        super
        validate!
      end

      # The face this edge derives from, as the {Relationship} type it was
      # parsed from. The inverse of FACE_TYPES; the canonical verbs that no
      # attested face names (`consolidates`) have no inverse.
      def self.face_type(type)
        FACE_TYPES.key(type) || type
      end

      # The edges one identifier's relation-bearing attributes state.
      #
      # The generic sources are the attributes every flavor shares through
      # the IEEE machinery: the parsed `relationships` faces (whose targets
      # ride the runtime `related_identifiers`), and the direct `supersedes`
      # / `revision_of` attributes an index row written before this change
      # carries. A wrapper flavor overrides Identifier.derive_relations for
      # its own shape: the consolidated bundles (iec, bsi, cen_cenelec and
      # their PFS aliases) state `consolidates` toward the first member, and
      # the ISO amendment states `amends` toward its base.
      #
      # @param attrs [Hash] the constructor attributes, before assignment
      # @return [Array<Components::Relation>] may be empty; never nil
      def self.derive(attrs)
        faces = Array(attrs[:relationships] || attrs["relationships"])
        edges = faces.map { |face| from_face(face) }
        edges.concat(direct_edges(attrs))
        edges.uniq
      end

      # The edge one parsed face states, or nil when the face carries no
      # target (an old row stores only `relationship_type`) or no type.
      def self.from_face(face)
        type = edge_type_of(face)
        targets = face_targets(face, :related_identifiers)
        return nil if type.nil? || targets.empty?

        new(
          type: type,
          targets: targets,
          intermediate_amendments:
            face_targets(face, :intermediate_amendments),
          approved_amendments_flag: approved_flag_of(face),
        )
      end

      # The face's edge type: nil for a face that states no type.
      def self.edge_type_of(face)
        face_type = face_value(face, :relationship_type)
        FACE_TYPES.fetch(face_type, face_type) if face_type.is_a?(String)
      end

      # The flag is carried only when the face states it, so `nil` — never
      # `false` — is what both construction paths store (the wire omits it
      # either way; the two paths must agree on the value too).
      def self.approved_flag_of(face)
        true if face_value(face, :approved_amendments_flag)
      end

      # The face's identifiers that can sit on the wire. Two kinds of
      # target never do, and both are prose the IEEE parser met inside a
      # face rather than a document:
      #
      # * a *degraded* target — the stand-in `parse_identifier_list` builds
      #   for related-id text that is not an identifier ("incorporating
      #   IEEE Std Qcd-2015"); its hash is `_type` plus the prose in
      #   `parenthetical_content` and nothing else;
      # * an *uncastable* target — one that does not survive the exact
      #   wire path an edge uses, lutaml's collection cast. A comma-list
      #   face parses its items through the whole IEEE grammar and an item
      #   can come out as a shape the cast resolves onto another class
      #   (a mis-split dual designation among them) — the edge would not
      #   round-trip and the pubid URN would refuse itself. The edge states
      #   only documents the graph can carry; the face itself keeps
      #   everything on `relationships`, exactly as before this change.
      def self.face_targets(face, name)
        identifier_list(face_value(face, name))
          .reject { |target| degraded_target?(target) || !castable?(target) }
      end

      def self.degraded_target?(target)
        hash = target.to_hash
        hash.size == 2 && hash.key?("parenthetical_content")
      end

      # The probe edge serializes and deserializes through lutaml exactly
      # as a real edge would; the target is castable when it comes back
      # as itself. The probe wire is a deterministic function of the
      # target's class and serialized state, so the verdict is memoized per
      # Ractor keyed by that wire: a repeated related reference (revision-of
      # targets recur across documents) skips the round trip's deserialize,
      # which includes a full re-parse of the target's render.
      #
      # The key is the probe WIRE, not `target.to_hash`: the wire is lutaml's
      # raw nested serialization and carries attributes that the canonical
      # `to_hash` drops (e.g. explicitly materialized boolean defaults), and
      # those extra keys are exactly what can send `from_hash` down the
      # legacy-wire normalization path — so two targets with one canonical
      # hash can yet have different wires, and only the wire decides.
      CASTABLE_CACHE_LIMIT = 4096

      def self.castable?(target)
        wire = new(type: SUPERSEDES, targets: [target]).to_hash
        cache = Pubid::RactorSupport.store(self)
        verdicts = (cache[:castable_verdicts] ||= {})
        return verdicts[wire] if verdicts.key?(wire)

        result = from_hash(wire).targets.first == target
        verdicts.clear if verdicts.size >= CASTABLE_CACHE_LIMIT
        verdicts[wire] = result
      rescue ::StandardError
        false
      end

      # The edges the direct relation attributes state.
      def self.direct_edges(attrs)
        edges = []
        identifier_list(attrs[:supersedes] || attrs["supersedes"])
          .then { |targets| edges << named_edge(SUPERSEDES, targets) }
        identifier_list(attrs[:revision_of] || attrs["revision_of"])
          .then { |targets| edges << named_edge(REVISES, targets) }
        edges.compact
      end

      # @return [Relation, nil] nil when +targets+ is empty
      def self.named_edge(type, targets)
        new(type: type, targets: targets) unless targets.empty?
      end

      # @return [Array<Pubid::Identifier>] the Identifier objects of +value+;
      #   a String target is parsed, a Hash is routed through from_hash, and
      #   anything else is dropped, because a target that is not an
      #   identifier cannot sit on the wire
      def self.identifier_list(value)
        Array(value).filter_map do |item|
          case item
          when ::Pubid::Identifier then item
          when ::Hash then ::Pubid::Identifier.from_hash(item)
          when String, ::Array then derive_targets(item)
          end
        end
      end
      private_class_method :identifier_list

      # Parse a target the way the IEEE builder does (`Identifier.parse` on
      # the extracted text); unparseable text yields no target. An Array is
      # a list of such texts.
      def self.derive_targets(value)
        targets = value.is_a?(::Array) ? value : [value]
        targets.filter_map do |text|
          text = text.to_s.strip
          next if text.empty?

          ::Pubid::Identifier.parse(text)
        rescue Pubid::Errors::Error, ::Parslet::ParseFailed
          nil
        end
      end
      private_class_method :derive_targets

      # Read one face field whether the face arrived as a Relationship
      # object (the parse path) or a Hash (a hand-built constructor call).
      def self.face_value(face, name)
        return face.public_send(name) if face.respond_to?(name)

        face[name.to_s] || face[name.to_sym] if face.is_a?(::Hash)
      end
      private_class_method :face_value

      def to_s
        rendered = "#{type} #{targets.join(', ')}"
        rendered += " as amended by #{intermediate_amendments.join(', ')}" if
          intermediate_amendments&.any?
        rendered += " and its approved amendments" if approved_amendments_flag
        rendered
      end

      def render(context: nil)
        to_s
      end

      # The edge every consolidated bundle states (issue #806): the chain
      # `BASE+A1+A2` folds its amendments into the first member, so the
      # bundle consolidates that document. Included by the consolidated
      # identifiers of iec, bsi, cen_cenelec and their PFS aliases — the
      # five classes that store their members in `identifiers`.
      module ConsolidatedEdge
        def derive_relations
          member = Array(identifiers).first
          return [] unless member

          [Relation.new(type: Relation::CONSOLIDATES, targets: [member])]
        end
      end

      private

      # lutaml constructs a wire element empty and assigns its attributes
      # afterwards, so the fully-empty state is an under-construction edge,
      # not a defect — only a state with values is validated.
      def validate!
        return if under_construction?

        validate_type!
        return if Array(targets).any?

        raise ArgumentError,
              "a relation edge needs targets: #{type} states none"
      end

      # The lutaml deserialization intermediate: no value set on any
      # attribute.
      def under_construction?
        type.nil? && Array(targets).empty? && intermediate_amendments.empty? &&
          approved_amendments_flag.nil?
      end

      def validate_type!
        return if type.is_a?(String) && TYPE_NAME.match?(type) &&
          VALID_TYPES.include?(type)

        raise ArgumentError,
              "Invalid relation type: #{type.inspect}. " \
              "Valid types: #{VALID_TYPES.join(', ')}"
      end
    end
  end
end
