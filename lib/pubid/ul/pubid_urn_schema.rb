# frozen_string_literal: true

module Pubid
  module Ul
    # The pubid-scheme URN of UL (pubid#930).
    #
    #   UL 62368-1:2020  →  urn:pubid:ul:std:62368-1:year-2020
    #
    # The number is the core of the only type; the edition year is an atom.
    PubidUrnSchema = Pubid::RactorSupport.shareable_value(Pubid::PubidUrn.define("ul") do
      atom "year", "year"
      atom "publisher.body", "pub"

      type "pubid:ul:standard", "std"
      type "pubid:ul:identifier", "id"
    end)
  end
end
