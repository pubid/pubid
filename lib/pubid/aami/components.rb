# frozen_string_literal: true

module Pubid
  module Aami
    # The value components of the AAMI flavor's tails.
    module Components
      # The publisher component is the shared one; re-exported so the
      # flavor's own `Components` constant keeps resolving it.
      Publisher = Pubid::Components::Publisher

      autoload :Amendment, "#{__dir__}/components/amendment"
    end
  end
end
