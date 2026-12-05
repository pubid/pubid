# frozen_string_literal: true

module Pubid
  module Evs
    module Identifiers
      # The EVS adoption of an ISO, IEC or joint ISO/IEC standard directly
      # (not via CEN). The amendment ("+A1:2024" / "/A1:2024") and
      # corrigendum ("+AC:2024" / "/AC:2024") faces it carries itself are the
      # shared EVS-level supplements on Pubid::Evs::Identifier.
      # Examples: "EVS-ISO 9001:2015", "EVS-IEC 62368-1:2020",
      # "EVS-ISO/IEC 20000-1:2013", "EVS-ISO 28000:2022+A1:2024"
      class InternationalAdoption < ::Pubid::Evs::Identifier
        attribute :intl_org, :string
        attribute :number, :string
        attribute :part, :string
        attribute :year, :string
      end
    end
  end
end
