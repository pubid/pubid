# frozen_string_literal: true

module Pubid
  module Bsh
    module Identifiers
      # A BSH nautical publication, printed as "BSH <number>" (the BSH-Nr.).
      class Publication < Identifier
        def self.type
          { key: :publication, web: :publication,
            title: "BSH publication", short: "BSH" }
        end
      end
    end
  end
end
