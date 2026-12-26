# frozen_string_literal: true

module Pubid
  module Aami
    module Components
      # One amendment of the store's amendment chain. AAMI prints an
      # amendment as a tail on the base designation rather than as a
      # document of its own, so the whole chain is a facet of one
      # identifier:
      #
      #   "ANSI/AAMI/IEC 60601-1-8:2006 & A1:2013 & A2:2021"
      #   "ANSI/AAMI/ISO 80369-3:2016/A1:2019"
      #   "ANSI/AAMI/IEC 62366-1:2015/(R)2021+AMD1:2020"
      #
      # The separator and the mark are spelling, but spelling the store is
      # consistent about: the ampersand chain is a stack of separate
      # amendments, the slash is a consolidated designation and the "+AMD"
      # is the IEC-style consolidated amendment. An amendment carries its own
      # date, and its own reaffirmation where the store prints one ("…
      # & A1:2013/(R)2017").
      class Amendment < Lutaml::Model::Serializable
        include ::Pubid::SubsetMatch
        include ::Pubid::EqualityIgnored

        attribute :separator, :string

        # The separator is spelling: "A1" written "& A1" or "/A1" is the same
        # amendment. Equality skips it (issue #656).
        equality_ignored :separator
        attribute :kind, :string
        attribute :number, :string
        attribute :year, :string
        attribute :reaffirmation, :string

        def to_s(**_opts)
          result = "#{separator}#{kind}#{number}"
          result += ":#{year}" if year
          result += "/(R)#{reaffirmation}" if reaffirmation
          result
        end

        def hash
          to_s.hash
        end

        def eql?(other)
          return false unless other.is_a?(self.class)

          to_s == other.to_s
        end
      end
    end
  end
end
