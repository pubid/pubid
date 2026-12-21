module Pubid
  module CenPfs
    module Identifiers
      # Concrete Adopted European Norm identifier type (PFS type `adopted_european_norm`).
      class AdoptedEuropeanNorm < Identifier
          TYPED_STAGES = [
          ].freeze

        def self.type
          { key: :aen, web: :adopted_european_norm, title: "Adopted European Norm", short: "EN" }
        end

        # The publisher default (feature 5): the type's own token
        # when the type is its designation, else the scheme default.
        def self.default_publisher
          ::Pubid::Components::Publisher.new(body: "EN")
        end

        attribute :publisher, ::Pubid::Components::Publisher, default: -> { self.class.default_publisher }

        # The adopted document (feature 4): the whole identity lives
        # on the nested ISO/IEC identifier, under the declared
        # model column (the uniform `base` renames the wrapper
        # slot — the codec's root-first walk and the from_hash
        # key read it).
        attribute :adopted, ::Pubid::Identifier, polymorphic: true

        # The printed adoption face (pubid#874): the input wrote the
        # bare EN designation ("EN 60065:2014") without the "IEC"
        # token the adoption prints. The identifier stays the adoption
        # of the IEC document; this spelling facet makes to_s render
        # the printed form (`==` skips it).
        attribute :implicit_adoption, :boolean
        equality_ignored :implicit_adoption

        def root
          adopted ? adopted.root : self
        end

        # MR "cen.iso.ts.21003-7": the publisher group fused, then the
        # adopted document's own MR string in place of a number.
        def mr_publisher
          mr_join(*([publisher] + Array(copublishers)).compact
            .map { |p| p.to_s.downcase })
        end

        def mr_number_with_part
          adopted ? adopted.to_mr_string : super
        end

        # The wrapper's own edition face (the declared glued ED
        # form): the hook lifts the trailing face+ordinal out of
        # the adopted run onto this column.
        attribute :edition, ::Pubid::Components::Edition

        # The scheme-canonical wire tag declared in the definition:
        # to_hash stays byte-identical with the scheme's coded
        # flavor, and this flavor's own from_hash routes the tag
        # to this class.
        def self.polymorphic_name
          "pubid:cencenelec:adopted-european-norm"
        end
      end
    end
  end
end
