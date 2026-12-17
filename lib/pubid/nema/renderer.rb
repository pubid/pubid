# frozen_string_literal: true

module Pubid
  module Nema
    # Human-readable renderer for NEMA identifiers.
    #
    # Produces strings like:
    #   "NEMA MG 10070-2026"
    #   "ANSI/NEMA MW 01000-2025" (the store's "ANSI NEMA ..." alias
    #     normalizes to the slash joint prefix)
    #   "ANSI/NEMA C78.377-2017 (R2024)"
    #   "ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020)"
    #
    # Registered as the `:human` format in the NEMA format registry.
    class Renderer < ::Pubid::Renderers::Base
      def render(context: nil, **opts)
        id = @id
        result = +""
        result << publisher_group(id)
        result << " "
        result << "Standard " if id.standard_keyword
        result << designation(id)
        result << year_portion(id)
        result << affirmation_portion(id)
        result
      end

      private

      # "NEMA", "ANSI/NEMA", "ANSI/ASHRAE/NEMA".
      def publisher_group(id)
        group = Array(id.copublishers).map(&:to_s)
        group << (id.publisher ? id.publisher.to_s : "NEMA")
        group.join("/")
      end

      # "MG 10070", "C78.377" or "250".
      def designation(id)
        number = id.number.to_s
        return number unless id.series

        separator = id.series_separator || " "
        "#{id.series}#{separator}#{number}"
      end

      def year_portion(id)
        return "" unless id.year

        "#{id.date_separator || '-'}#{id.year}"
      end

      def affirmation_portion(id)
        return "" unless id.affirmation_kind && id.affirmation_year

        " (#{id.affirmation_kind}#{id.affirmation_year})"
      end
    end
  end
end
