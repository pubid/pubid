module Pubid
  module BsiPfs
    module Identifiers
      # Concrete Addendum Document identifier type (PFS type `addendum_document`).
      class AddendumDocument < Identifier
          TYPED_STAGES = [
          ].freeze

        def self.type
          { key: :ad, web: :addendum_document, title: "Addendum Document", short: "Addendum" }
        end

        # The publisher default (feature 5): the type's own token
        # when the type is its designation, else the scheme default.
        def self.default_publisher
          ::Pubid::Components::Publisher.new(body: "BS")
        end

        attribute :publisher, ::Pubid::Components::Publisher, default: -> { self.class.default_publisher }
        attribute :type, ::Pubid::Components::Type, default: -> { self.class.default_type }

        def self.default_type
          ::Pubid::Components::Type.new(abbr: type[:short])
        end

        # The wrapper's base document (the declared `wrapper:`
        # surface): the leaf built from the same captures,
        # carried under the uniform `base` slot.
        attribute :base, ::Pubid::BsiPfs::Identifier

        def root
          base ? base.root : self
        end

        # The wrapper carries no identity of its own (the coded
        # RootIdentity shape): the MR slug reads the base document.
        def mr_number_with_part
          base ? base.mr_number_with_part : super
        end

        def mr_year
          base ? base.mr_year : super
        end

        # The declared render-only facets: the face reads them
        # off the object, the wire never carries them.
        def self.compact_hash(_model, hash)
          hash.delete("addendum_type")
        end

        # The scheme-canonical wire tag declared in the definition:
        # to_hash stays byte-identical with the scheme's coded
        # flavor, and this flavor's own from_hash routes the tag
        # to this class.
        def self.polymorphic_name
          "pubid:bsi:addendum-document"
        end
      end
    end
  end
end
