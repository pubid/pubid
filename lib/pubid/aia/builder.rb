# frozen_string_literal: true

module Pubid
  module Aia
    # Builds an AIA identifier from the parsanol bound tree.
    #
    # The series token drives the type dispatch — "MS" is a military
    # standard, "AIA"/"SGC" a specification, and every other series a part
    # standard — so the tree needs no separate type marker.
    class Builder < Pubid::Builder::Base
      def self.build(parsed_data)
        new.build(parsed_data)
      end

      private

      def default_identifier_class
        Identifiers::PartStandard
      end

      def select_class(data)
        return Identifiers::Report if data.key?(:report_series)

        case data[:series]
        when "MS" then Identifiers::MilitaryStandard
        when "AIA", "SGC" then Identifiers::Specification
        else default_identifier_class
        end
      end

      def cast(type, value)
        case type
        when :copublisher
          # One co-publisher captures per joint face ("AIA/NAS 979"); the
          # inherited collection carries it.
          { copublishers: [Components::Publisher.new(body: value.to_s)] }
        when :series, :series_separator, :number, :dash_number, :style,
             :range_end, :revision, :revision_marker, :report_series
          value.to_s
        when :all_parts
          nil
        else
          raise ArgumentError, "Unknown parameter type: #{type}"
        end
      end
    end
  end
end

Pubid::Aia::Builder.prepend(Pubid::Builder::AllPartsWrap)
