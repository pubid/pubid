# frozen_string_literal: true

module Pubid
  module Iec
    module Identifiers
      # Technology and Market Outlook Paper identifier class (pubid#830)
      # Single Responsibility: Represents IEC TMOP documents
      #
      # A title-bearing publication: the designation's number slot holds
      # the document's TITLE ("IEC Technology and Market Outlook Paper
      # MSWtE:2023"), the way the White Paper, the Technology Report and
      # the Trend Report do.
      class TechnologyAndMarketOutlookPaper < Base
        # The full phrase is the type abbreviation (the grammar's
        # title_bearing_type spells it out; the typed-stage table lists it
        # so the generic type slot admits it too).
        TYPED_STAGES = Pubid::RactorSupport.shareable_value([
          Pubid::Components::TypedStage.new(
            code: :tmop,
            stage_code: :published,
            type_code: :tmop,
            abbr: ["Technology and Market Outlook Paper"],
            name: "Technology and Market Outlook Paper",
            harmonized_stages: %w[60.00 60.60],
          ),
        ].freeze)

        def self.type
          { key: :tmop,
            web: :technology_and_market_outlook_paper,
            title: "Technology and Market Outlook Paper",
            short: "Technology and Market Outlook Paper" }
        end
      end
    end
  end
end
