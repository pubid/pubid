# frozen_string_literal: true

module Pubid
  module Iso
    module Identifiers
      # Consolidated identifier — the "base+A<n>:<year>" publication of a
      # standard together with its amendment (issue #918):
      #
      #   ISO 23233:2016+A1:2017  ->  ISO 23233:2016+AMD1:2017
      #
      # The reseller prints the IEC consolidated convention with an `A`
      # token (`+A1:2017`); the canonical render is the IEC/ISO glued form
      # (`+AMD1:2017`). Members live in `identifiers` (base document first,
      # then the amendment/corrigendum layers) — the IEC/BSI/CEN shape.
      class ConsolidatedIdentifier < SingleIdentifier
        attribute :identifiers, Identifier,
                  polymorphic: true, collection: true,
                  initialize_empty: true

        # The document-graph edge (issue #806): the bundle consolidates its
        # first member.
        include ::Pubid::Components::Relation::ConsolidatedEdge

        key_value do
          map "identifiers",
              with: { to: :identifiers_to_kv, from: :identifiers_from_kv }
        end

        def identifiers_to_kv(model, doc)
          return unless model.identifiers&.any?

          doc.add_child(Lutaml::KeyValue::DataModel::Element.new(
                          "identifiers", model.identifiers.map(&:to_hash)
                        ))
        end

        def identifiers_from_kv(model, value)
          model.identifiers = Array(value).map do |hash|
            ::Pubid::Iso::Identifier.from_hash(hash)
          end
        end

        # The base member's own identity, delegated like the IEC
        # consolidated shape (publisher stripping, annotation and the
        # urn:iso:std: base read these). The inherited converters must not
        # re-serialize the delegated values at the wrapper top level.
        def publisher
          identifiers&.first&.publisher
        end

        def copublishers
          identifiers&.first&.copublishers
        end

        def number
          identifiers&.first&.number
        end

        def part
          identifiers&.first&.part
        end

        def subpart
          identifiers&.first&.subpart
        end

        def date
          identifiers&.first&.date
        end

        def typed_stage
          identifiers&.first&.typed_stage
        end

        def stage
          identifiers&.first&.stage
        end

        # Delegated-field suppression: the wrapper serializes only its own
        # `identifiers` and `relations`. Without these no-ops the inherited
        # converters would write the delegated readers above as top-level
        # keys beside the base member (the IEC DelegatedFieldSuppression
        # defect).
        def number_to_kv(_model, _doc); end
        def part_to_kv(_model, _doc); end
        def subpart_to_kv(_model, _doc); end
        def stage_iteration_to_kv(_model, _doc); end
        def year_to_kv(_model, _doc); end
        def month_to_kv(_model, _doc); end
        def day_to_kv(_model, _doc); end
        def undated_to_kv(_model, _doc); end
        def publisher_to_kv(_model, _doc); end
        def copublishers_to_kv(_model, _doc); end
        def stage_to_kv(_model, _doc); end

        def base_document
          identifiers&.first&.base_document || self
        end

        # The origin document. Members live in `identifiers` (not `base`), so
        # walk the first member to its root.
        def root
          identifiers&.first&.root || self
        end

        def supplements
          identifiers&.drop(1) || []
        end

        # Dropping the supplement layer yields the base standard alone, so
        # `exclude(:amendment)` / `exclude(:supplement)` peel the
        # composition to the document it consolidates.
        def drop_supplements
          identifiers&.first || self
        end

        # "ISO 23233:2016+AMD1:2017": the base member, then each supplement
        # member behind the glued IEC/ISO canonical tail.
        def to_s(**opts)
          return super if opts[:format] && opts[:format] != :human

          base, *supplements = identifiers
          head = base&.to_s(**opts.except(:annotated))
          tail = supplements.map { |member| consolidated_suffix(member) }
          annotate_plain_render([head, *tail].compact.join, **opts)
        end

        def consolidated_suffix(member)
          token = case member
                  when Amendment then "AMD"
                  when Corrigendum then "COR"
                  end
          return "+#{member}" unless token

          suffix = "+#{token}#{member.number}"
          suffix += ":#{member.date.render}" if member.date&.present?
          suffix
        end

        # The base member's own MR, then each supplement member behind a
        # `plus-` marker (the IEC/CEN consolidated slug shape), so the
        # consolidated form never shares a slug with the standalone
        # "/Amd N:year" whose MR is `_amd.N.YYYY`.
        def to_mr_string
          base, *supplements = identifiers
          return "" unless base

          ([base.to_mr_string] +
            supplements.filter_map do |member|
              suffix = member.mr_supplement_suffix
              "plus-#{suffix}" if suffix
            end).join(::Pubid::Renderers::MrString::SEPARATOR_SUPPLEMENT)
        end

        def self.type
          { key: :consolidated,
            web: :consolidated_identifier,
            title: "Consolidated Identifier",
            short: "CONSOLIDATED" }
        end
      end
    end
  end
end
