# frozen_string_literal: true

module Pubid
  module Ansi
    # Human-readable renderer for ANSI identifiers.
    #
    # Produces strings like:
    #   "ANSI X3.4"
    #   "ANSI/ISO 9899"
    #   "ANSI X9.8-1:2007"
    #   "ANSI X9.62-2005"  (date_separator "-")
    #
    # The renderer is registered as the `:human` format in the ANSI format
    # registry and invoked via `render(format: :human)`.
    class Renderer < ::Pubid::Renderers::Base
      def render(context: nil, **opts)
        id = @id

        # "ANSI/ISA-5.1-2009" keeps its dash; the space is the default.
        result = [
          publisher_portion(id, context),
          number_portion(id, context),
        ].join(id.number_separator || " ")

        result << language_portion(id) if id.languages&.any?
        result << affirmation_portion(id)

        result
      end

      private

      # The reaffirmation/supersession mark (" (R2010)", " (S2014)") renders
      # after the languages, as the deposit prints it (pubid-grammar#183).
      def affirmation_portion(id)
        if id.affirmation_kind && id.affirmation_year
          " (#{id.affirmation_kind}#{id.affirmation_year})"
        else
          ""
        end
      end

      def publisher_portion(id, context)
        if id.copublishers&.any?
          ([id.publisher] + id.copublishers).map { |p| p.render(context:) }.join("/")
        else
          id.publisher.render(context:)
        end
      end

      def number_portion(id, context)
        [
          id.number,
          (id.part ? "-#{id.part}" : ""),
          (id.revision ? "-#{id.revision}" : ""),
          date_portion(id, context),
        ].join
      end

      # "ANSI X9.62-2005" keeps its dash; the colon is the default.
      def date_portion(id, context)
        return "" unless id.date

        "#{id.date_separator || ':'}#{id.date.render(context:)}"
      end

      def language_portion(id)
        return "" unless id.languages&.any?

        "(#{id.languages.map(&:code).join(',')})"
      end
    end
  end
end
