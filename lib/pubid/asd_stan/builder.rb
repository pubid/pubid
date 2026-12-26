# frozen_string_literal: true

module Pubid
  module AsdStan
    # Builds an ASD-STAN identifier from the parsanol bound tree.
    #
    # The tree carries one dispatch key per face (the captured type/series
    # markers); everything else is a model attribute. The dispatch keys are
    # parse-only — they never reach the model, because the concrete class
    # already carries the type (and `_type` serializes it).
    class Builder < Pubid::Builder::Base
      # The prEN/EN/TR marker of the European faces, by the class it names.
      # Kept as constants' NAMES so the autoloads stay lazy.
      EUROPEAN_TYPES = {
        "prEN" => "ProposedEuropeanStandard",
        "EN" => "EuropeanStandard",
        "TR" => "TechnicalReport",
      }.freeze

      def self.build(parsed_data)
        new.build(parsed_data)
      end

      private

      def default_identifier_class
        Identifiers::IpsSpecification
      end

      # The face a bound tree names: the European type marker, the STE marker,
      # the SMS marker, or (no marker at all) an S-Series specification.
      def select_class(data)
        if data.key?(:european_type)
          Identifiers.const_get(EUROPEAN_TYPES.fetch(data[:european_type]))
        elsif data.key?(:ste_marker)
          Identifiers::SimplifiedTechnicalEnglish
        elsif data.key?(:sms_marker)
          Identifiers::SafetyManagementStandard
        else
          default_identifier_class
        end
      end

      def cast(type, value)
        case type
        when :publisher_prefix
          # The captured prefix carries the space that joins it to the code;
          # the model keeps the token and the renderer prints the join.
          value.to_s.strip
        when :number, :year, :date_separator, :provisional_edition,
             :corrigendum, :corrigendum_number, :corrigendum_separator,
             :spec_letter, :code_separator, :issue, :issue_marker,
             :issue_separator, :supplement
          value.to_s
        when :european_type, :ste_marker, :sms_marker, :all_parts
          nil
        else
          raise ArgumentError, "Unknown parameter type: #{type}"
        end
      end
    end
  end
end

Pubid::AsdStan::Builder.prepend(Pubid::Builder::AllPartsWrap)
