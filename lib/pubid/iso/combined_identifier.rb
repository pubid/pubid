# frozen_string_literal: true

module Pubid
  module Iso
    # Identifier that represents a supplement to a base identifier.
    class CombinedIdentifier < Identifier
      attribute :base, Identifier, polymorphic: true
      attribute :additional_identifiers, ::Pubid::Identifier,
                polymorphic: true, collection: true
      attribute :type, :string, default: -> { "combined_identifier" }

      key_value do
        map "base", with: { to: :base_to_kv, from: :base_from_kv }
        map "additional_identifiers",
            with: { to: :additional_identifiers_to_kv,
                    from: :additional_identifiers_from_kv }
      end

      def base_to_kv(model, doc)
        return unless model.base

        doc.add_child(Lutaml::KeyValue::DataModel::Element.new(
                        "base", model.base.to_hash
                      ))
      end

      def base_from_kv(model, value)
        model.base = ::Pubid::Iso::Identifier.from_hash(value) if value
      end

      def additional_identifiers_to_kv(model, doc)
        return if model.additional_identifiers.nil? ||
          model.additional_identifiers.empty?

        doc.add_child(Lutaml::KeyValue::DataModel::Element.new(
                        "additional_identifiers",
                        model.additional_identifiers.map(&:to_hash),
                      ))
      end

      def additional_identifiers_from_kv(model, value)
        model.additional_identifiers = Array(value).map do |hash|
          ::Pubid::Identifier.from_hash(hash)
        end
      end

      # `**opts` carries render flags this list does not name (`annotated:`),
      # which the closed signature used to reject outright.
      def to_s(lang: :en, lang_single: false, **opts)
        [
          base.to_s(lang: lang, lang_single: lang_single, **opts),
          additional_identifiers.map do |id|
            id.to_s(lang: lang, lang_single: lang_single, **opts)
          end,
        ].flatten.join(" | ")
      end
    end
  end
end
