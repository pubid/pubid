# frozen_string_literal: true

module Pubid
  module Evs
    module Identifiers
      # The Estonian word-designated companion publication: "EVS 18001
      # Rakendusjuhised" (Guidelines for Implementation of EVS 18001). The
      # printed word rides its own attribute; the number is the base
      # standard's.
      class Guidelines < ::Pubid::Evs::Identifier
        attribute :number, :string
        attribute :evs_word, :string
      end
    end
  end
end
