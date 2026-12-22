# frozen_string_literal: true

module Pubid
  module Bsh
    PubidUrnSchema = Pubid::RactorSupport.shareable_value(Pubid::PubidUrn.define("bsh") do
      type "pubid:bsh:identifier", "id"
      type "pubid:bsh:publication", "publication"
    end)
  end
end
