# frozen_string_literal: true

require "lutaml/model"

module Pubid
  module Sae
    module Components
      # The SAE document family: the letters before the number.
      #
      # +abbr+ holds the printed form (+AMS-QQ-A+). SAE's DOI suffixes drop
      # the hyphens (+10.4271/amsqqa250_4b+), so the parser reads both
      # spellings and the builder stores the printed one (see
      # +.canonical+).
      class Type < Lutaml::Model::Serializable
        include ::Pubid::SubsetMatch

        # Printed form => the separator SAE prints between it and the number.
        # A family transferred from a military or industry series keeps that
        # series' hyphen (+AMS-QQ-A-250+, +GEIA-STD-0001+, +EIA-649+); the
        # SAE-native families print the number glued (+AMS4121J+, +J3016+).
        # The grammar's +doc_type+ alternatives list exactly these keys plus
        # their hyphen-free spellings; +spec/pubid/sae/type_table_spec.rb+
        # keeps the two in step.
        TYPES = {
          "AMS" => "", "AS" => "", "J" => "", "ARP" => "", "AIR" => "",
          "MA" => "", "MAM" => "", "MAP" => "", "JA" => "", "MS" => "",
          "ARD" => "", "TSB" => "", "CMB" => "", "SSB" => "",
          "CRP" => "-", "USCAR" => "-",
          "EIA" => "-", "EIA-IS" => "-", "EIA-STD" => "-",
          "GEIA" => "-", "GEIA-STD" => "-", "GEIA-HB" => "-", "GEIA-OP" => "-",
          "GEIA-TB" => "-",
          "AMS-STD" => "-", "AMS-DTL" => "-", "AMS-WW-T" => "-",
          "AMS-QQ-A" => "-", "AMS-QQ-C" => "-", "AMS-QQ-N" => "-",
          "AMS-QQ-P" => "-", "AMS-QQ-S" => "-", "AMS-QQ-W" => "-",
          "AMS-PRF" => "-",
          "AMS-A" => "-", "AMS-B" => "-", "AMS-C" => "-", "AMS-D" => "-",
          "AMS-F" => "-",
          "AMS-G" => "-", "AMS-H" => "-", "AMS-I" => "-", "AMS-L" => "-",
          "AMS-M" => "-", "AMS-P" => "-", "AMS-R" => "-", "AMS-S" => "-",
          "AMS-T" => "-", "AMS-W" => "-",
          # The wave-4 tracker families (relaton-data-sae#5): the legacy and
          # project families the SAE DOI suffixes print without a separator
          # ("SAE CRB1", "SAE TAHB0009", "SAE SAE1001"), and the joint ones
          # whose printed form keeps the punctuation ("SAE ISO/SAE21434",
          # "SAE IEEE/SAEAS6675", "SAE IAASS-SSI-1700", "SAE SS_V2X_001").
          "CRB" => "", "CS" => "", "CTI" => "", "DMG" => "", "EDIB" => "",
          "EMCB" => "", "EQB" => "", "GEB" => "", "HEB" => "", "HRCS-PRP" => "",
          "IA" => "", "IAASS-SSI" => "-", "ICS" => "", "IEEE/SAEAS" => "",
          "IEEEEIA" => "", "I/S" => "", "ISO/SAE" => "", "RB" => "", "RS" => "",
          "SAE" => "", "SMSOLUTIONS" => "", "SS_V2X" => "_", "STD" => "",
          "SYSB" => "", "TAHB" => "", "TASTD" => "", "TB" => ""
        }.freeze

        # Hyphen-free spelling => printed form.
        CANONICAL = TYPES.keys.to_h { |abbr| [abbr.delete("-"), abbr] }.freeze

        # The lettered legacy families the grammar's legacy_type rule reads
        # (AE4L, AMSHHG and AMSLP print the number glued or after a hyphen;
        # ARIC, ANSIB and B — the ANSI B92 splines SAE took over — keep the
        # ANSI spelling). They are outside TYPES because their number shape
        # differs (legacy_number carries a decimal), so the doc_type drift
        # check does not govern them; spec/pubid/sae/type_table_spec.rb
        # pins the legacy_type alternatives against this table instead. The
        # separator is the one the family prints ("SAE B-92.1",
        # "SAE AE4L-78" against the glued AMSHHG101).
        LEGACY_TYPES = {
          "AE4L" => "-", "B" => "-", "ARIC" => "", "ANSIB" => "",
          "AMSHHG" => "", "AMSLP" => "", "Z" => ""
        }.freeze

        # The families whose revision is a dash number (+USCAR2-6+ is
        # USCAR-2 Revision 6), not a letter.
        DASH_REVISION = %w[USCAR].freeze

        # The families whose trailing +M+ marks the metric edition of a
        # document (+J174M+), not a revision.
        METRIC_SUFFIX = %w[J JA].freeze

        attribute :abbr, :string

        # @param spelling [String] +AMSQQA+, +AMS-QQ-A+ or +ams-qq-a+
        # @return [String, nil] the printed form, nil for an unknown family
        def self.canonical(spelling)
          CANONICAL[spelling.to_s.upcase.delete("-")]
        end

        # The separator printed between this family and its number.
        def separator
          TYPES.fetch(abbr.to_s) { LEGACY_TYPES.fetch(abbr.to_s, "") }
        end

        def to_s
          render
        end

        def render(context: nil)
          abbr.to_s
        end
      end
    end
  end
end
