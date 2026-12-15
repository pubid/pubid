# frozen_string_literal: true

module Pubid
  module CenCenelec
    module Identifiers
      # A publication bundling several numbers of one series under a slash
      # run: "EN 116205/116206/116204:2005". The first number is the
      # designation's own (`number`); the rest ride `bundle_numbers` in
      # printed order and render "/"-joined after it.
      class BundledIdentifier < SingleIdentifier
        attribute :bundle_numbers, :string, collection: true
      end
    end
  end
end
