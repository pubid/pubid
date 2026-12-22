# frozen_string_literal: true

module Pubid
  module Iso
    module Identifiers
      class Directives < SingleIdentifier
        # A plain string ("JTC 1"). The serialized form flattens from
        # `{"value" => "JTC 1"}` to `"JTC 1"`, so the 5 directives rows of
        # relaton-data-iso need a re-crawl; no compatibility shim is kept.
        attribute :subgroup, :string

        # Merges with Identifier's block (base attributes); only adds the
        # Directives-specific subgroup so it survives to_hash/from_hash.
        key_value do
          map "subgroup", to: :subgroup
        end

        TYPED_STAGES = Pubid::RactorSupport.shareable_value([
          ::Pubid::Components::TypedStage.new(
            code: :pubguide,
            stage_code: :published,
            type_code: :dir,
            abbr: ["DIR", "Directives Part", "Directives, Part", "Directives,",
                   "Directives"],
            short_abbr: "DIR",
            long_abbr: "Directives, Part",
            name: "Directives",
            harmonized_stages: %w[60.00 60.60],
          ),
        ].freeze)

        def self.type
          { key: :dir,
            web: :directives, title: "Directives", short: "DIR" }
        end

        def to_s(**opts)
          context = build_rendering_context(
            nil, format: :human, **opts.except(:with_publisher)
          )
          rendered = Pubid::Renderers::DirectivesRenderer.new(self)
            .render(context:, **opts.slice(:with_edition))
          apply_with_publisher(rendered, :human, opts[:with_publisher])
        end

        # Directives use a different URN scheme: urn:iso:doc instead of urn:iso:std
        # Format: urn:iso:doc:{publisher}[:{subgroup}][:{subgroup_number}]:dir[:{number}][:{part}][:{year}]
        def to_urn
          parts = ["urn", "iso", "doc"]

          copubs = copublishers || []
          parts << ([publisher] + copubs).map(&:body).map(&:downcase).join("-")

          if subgroup
            subgroup_parts = subgroup.split
            parts << subgroup_parts[0].downcase if subgroup_parts[0]
            parts << subgroup_parts[1] if subgroup_parts[1]
          end

          parts << "dir"

          parts << number.to_s if number
          parts << part.to_s.downcase if part
          parts << date.year if date

          parts.join(":")
        end
      end
    end
  end
end
