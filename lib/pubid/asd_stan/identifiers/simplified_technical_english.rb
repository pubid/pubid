# frozen_string_literal: true

module Pubid
  module AsdStan
    module Identifiers
      # The ASD Simplified Technical English specification, ASD-STE100. ASD
      # publishes it (the STE page and the catalogue both credit ASD, not the
      # ASD-STAN programme), so the publisher default differs from the
      # flavor's; the "ASD-STE" token is the type's own marker.
      #
      # - ASD-STE100
      # - ASD-STE100 Issue 8
      # - ASD-STE100-Issue 8 (the shop's glued marker)
      class SimplifiedTechnicalEnglish < Pubid::AsdStan::Identifier
        attribute :publisher, Components::Publisher, default: -> {
          Components::Publisher.new(body: "ASD")
        }

        def self.type
          { key: :ste, title: "Simplified Technical English", short: "ASD-STE" }
        end
      end
    end
  end
end
