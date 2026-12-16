# frozen_string_literal: true

module Pubid
  module Evs
    module Identifiers
      # The EVS adoption of a foreign standard it does not wrap as a nested
      # identifier: an ISO, IEC or joint ISO/IEC standard directly (not via
      # CEN), an ETSI European Telecommunication Standard (the "ETS" face,
      # relaton-data-evs#5), and the EN ISP face ("EN ISP 10607-1:1999", the
      # European adoption of an ISO/IEC International Standardized Profile —
      # the CEN spine has no ISP publisher, so the printed prefix is the org
      # token). The amendment ("+A1:2024" / "/A1:2024") and corrigendum
      # ("+AC:2024" / "/AC:2024") faces a direct adoption carries itself are
      # the shared EVS-level supplements on Pubid::Evs::Identifier; the ETS
      # face's ETSI ordinal ("ed.1") sits in the edition slot the shared base
      # declares.
      # Examples: "EVS-ISO 9001:2015", "EVS-IEC 62368-1:2020",
      # "EVS-ISO/IEC 20000-1:2013", "EVS-ISO 28000:2022+A1:2024",
      # "EVS-ETS 300 049-1 ed.1:1994", "EVS-EN ISP 10607-1:1999"
      class InternationalAdoption < ::Pubid::Evs::Identifier
        attribute :intl_org, :string
        attribute :number, :string
        attribute :part, :string
        attribute :year, :string
        # "EVS-ISO 1928-MOD:2021": the modified-adoption marker ("MOD")
        # the EVS shop prints after the number.
        attribute :modification, :boolean, default: -> { false }
      end
    end
  end
end
