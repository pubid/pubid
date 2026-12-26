# frozen_string_literal: true

module Pubid
  module Aami
    # Builds an AAMI identifier from the parsanol bound tree.
    class Builder < Pubid::Builder::Base
      def self.build(parsed_data)
        new.build(parsed_data)
      end

      private

      def default_identifier_class
        Identifiers::Standard
      end

      def cast(type, value)
        case type
        when :publisher
          Components::Publisher.new(body: value.to_s)
        when :copublishers
          Array(value).map do |entry|
            body = entry.is_a?(Hash) ? entry[:copublisher] : entry
            Components::Publisher.new(body: body.to_s)
          end
        when :accreditors
          Array(value).map do |entry|
            body = entry.is_a?(Hash) ? entry[:accreditor] : entry
            Components::Publisher.new(body: body.to_s)
          end
        # The grammar binds each amendment as a row of its captures: the
        # separator it prints with, the mark, the number, the date and the
        # reaffirmation the store prints after it.
        when :amendments
          Array(value).filter_map do |entry|
            next unless entry.is_a?(Hash)

            Aami::Components::Amendment.new(
              separator: entry[:amendment_separator]&.to_s,
              kind: entry[:amendment_kind]&.to_s,
              number: entry[:amendment_number]&.to_s,
              year: entry[:amendment_year]&.to_s,
              reaffirmation: entry[:amendment_reaffirmation]&.to_s
            )
          end
        when :series, :number, :year, :reaffirmation, :variant, :adoption,
             :corrigendum, :amendments_note, :historical
          value.to_s
        # The grammar captures the printed "(PS)"; the mark itself is "PS",
        # so the URN and the slug carry the mark and the renderer sets it.
        when :ps_marker
          value.to_s.delete("()")
        when :all_parts
          nil
        else
          raise ArgumentError, "Unknown parameter type: #{type}"
        end
      end
    end
  end
end

Pubid::Aami::Builder.prepend(Pubid::Builder::AllPartsWrap)
