# frozen_string_literal: true

require "lutaml/model"

module Pubid
  module Cie
    module Identifiers
      # Corrigendum identifier for CIE.
      # Wraps a nested base — a Standard, or a Supplement when the
      # corrigendum applies to a supplement (CIE 198-SP1.4:2011/Cor1:2013).
      # The corrigendum suffix is a clean trailing addition on the base's
      # rendering. Two attested faces:
      # - "/CorN:year" for the numbered Corrigenda records
      #   (CIE 232:2019/Cor1:2020, CIE 198-SP1.4:2011/Cor1:2013);
      # - "-CorN" for the consolidated correction that carries no
      #   corrigendum year of its own (CIE 249:2022-Cor1, published with
      #   DOI 10.25039/TR.249.2022.Cor1).
      # The grammar pairs each face with its year: the slash face always
      # carries +year+, the dash face never does. +year+ therefore selects
      # the face on rendering, so no separate spelling attribute is stored.
      class Corrigendum < SupplementIdentifier
        # +number+ (the "CorN" ordinal) is inherited from SupplementIdentifier.
        # The corrigendum's own year — SupplementIdentifier descends from the
        # base Identifier (not SingleIdentifier), so there is no inherited year.
        # Nil on the consolidated dash face.
        attribute :year, :string

        # Uniform supplement interface (shared with Supplement).
        def supplement_type
          :corrigendum
        end

        def supplement_year
          year
        end

        def to_s(**opts)
          suffix = year ? "/Cor#{number}:#{year}" : "-Cor#{number}"
          annotate_plain_render("#{base}#{suffix}", **opts)
        end
      end
    end
  end
end
