# frozen_string_literal: true

module Pubid
  module Sae
    # Builds a Pubid::Sae::Identifier from the grammar's bound captures.
    #
    # The grammar only segments the code (data/parg/sae.json):
    # +type number [dash] [tail] [/part [part_tail]] [_A amendment] [date]+.
    # The meaning of each segment is decided here, because it depends on the
    # family:
    #
    # * +type+ is stored in its printed form (+AMSQQA+ -> +AMS-QQ-A+); a
    #   lettered legacy family (AE4L, AMSHHG, ...) and a certified-power
    #   manufacturer family (CPGM, CPFD, ...) are outside the type table and
    #   keep their captured spelling.
    # * A one-letter +tail+ or +part_tail+ is the revision (+AMS4121J+,
    #   +AS22520/45A+), except the +M+ of a J or JA report, which marks the
    #   metric document (+J174M+) and stays in the number.
    # * A longer tail names another document (+J1939DA+, the digital annex;
    #   +J2735SET+) and stays in the number, so it keeps its own index bucket.
    # * A +dash+ is a USCAR revision (+USCAR2-6+); in every other family it
    #   is part of the number (+J1939-71+, +EIA649-2+).
    #
    # 0.3.0 adds the families the index was dropping (relaton-data-sae#5,
    # pubid-grammar#187). Their captures have no dedicated model slot; like
    # the lettered tail above, they fold into the designation the printed
    # code carries, so every variant document keeps its own bucket and the
    # render is a fixed point:
    #
    # * A supplement (+AS1339SUP1A+) or appendix (+AS9000-APPNDX1A+) is a
    #   document keyed on its parent: +SUP<n>+ / +-APPNDX<n>+ fold into
    #   +number+, its revision letter is the +revision+.
    # * An AMS material part (+AMS03_28PT1A+) folds
    #   +_<material>PT<part>+ into +number+; its revision letter is the
    #   +revision+.
    # * A section of a slash part (+ARP4102/5SECT1+) prints as part of the
    #   part: +part+ becomes +5SECT1+, which the part rule reads back.
    # * A certified-power programme code (+CPGM1_07LH6_LC9+) folds the
    #   underscored +project_code+ into +number+: one bucket per certified
    #   product.
    # * A mark (+AS6500A_CKLST+, +ARP4754A_PL_009+) names a variant document
    #   printed AFTER the revision letter, where the designation's print
    #   order (number /part revision _A amendment) cannot reach: the whole
    #   printed designation folds into +number+.
    class Builder < Pubid::Builder::Base
      # One entry per capture the grammar may bind before a mark, in
      # printed order, each with the face it prints.
      MARKED_SEGMENTS = Pubid::RactorSupport.shareable_value([
        [:material_number,
         ->(d) { "_#{d[:material_number]}PT#{d[:material_part]}" }],
        [:appendix, ->(d) { "-APPNDX#{d[:appendix]}" }],
        [:dash, ->(d) { "-#{d[:dash]}" }],
        [:supplement, ->(d) { "SUP#{d[:supplement]}" }],
        [:tail, ->(d) { d[:tail].to_s }],
        [:part, ->(d) { "/#{d[:part]}" }],
        [:amendment, ->(d) { "_A#{d[:amendment]}" }],
        [:mark, ->(d) { "_#{d[:mark]}" }],
        [:dot_mark, ->(d) { ".#{d[:dot_mark]}" }],
      ].freeze)

      def self.build(parsed_data)
        new.build(parsed_data)
      end

      def build(data)
        data = flatten_array(data) if data.is_a?(Array)
        data = data.transform_keys(&:to_sym)
        Identifier.new(**attributes_for(data))
      end

      private

      def default_identifier_class
        Identifier
      end

      def attributes_for(data)
        type = type_for(type_spelling(data))
        attrs = { type: type, number: data[:number].to_s }
        attrs[:number] = marked_designation(data) if data[:mark] || data[:dot_mark]
        apply_code(attrs, type, data) unless data[:mark] || data[:dot_mark]
        attrs[:amendment] = data[:amendment].to_s if data[:amendment]
        attrs[:date] = date_for(data) if data[:year]
        attrs[:reaffirmation] = data[:reaffirmation].to_s if data[:reaffirmation]
        attrs[:supersession] = data[:supersession].to_s if data[:supersession]
        attrs
      end

      # The unmarked code: the designation segments fold in the grammar's
      # capture order.
      def apply_code(attrs, type, data)
        apply_programme_code(attrs, data)
        apply_material_part(attrs, data)
        apply_appendix(attrs, data)
        apply_series(attrs, type, data)
        apply_part(attrs, data)
      end

      # The segments between the appendix and the part: the dash number,
      # the supplement and the tail — or an AS Amendment Record
      # (AS12810AR-6), whose AR suffix prints before the dash number.
      def apply_series(attrs, type, data)
        if amendment_record?(type.abbr, data)
          apply_amendment_record(attrs, data)
        else
          apply_dash(attrs, type.abbr, data[:dash])
          apply_supplement(attrs, data)
          apply_tail(attrs, type.abbr, data[:tail], part: data[:part])
        end
      end

      # An AS Amendment Record (AS12810AR-6, AS12840AR-5): the AR suffix
      # prints before the dash number, where the grammar's capture order
      # (number, dash, tail) cannot reach. The pre-parse hands it over as
      # AS12810-6AR; put the printed order back — number "12810AR-6", which
      # the renderer prints verbatim, so the designation is its own fixed
      # point and every record keeps its own index bucket.
      def amendment_record?(abbr, data)
        abbr == "AS" && data[:tail].to_s == "AR" && data[:dash]
      end

      def apply_amendment_record(attrs, data)
        attrs[:number] += "#{data[:tail]}-#{data[:dash]}"
      end

      # The family token as one spelling. AMS and MA print their sub-family
      # after the family token with the number's separator ("SAE AMS DTL
      # 22499B", "SAE MA P21600B") and the GEIA/EIA/TA families reach it with
      # the family hyphen lost ("SAE GEIAS TD0006C" is GEIA-STD-0006C), so the
      # grammar captures the family and the class apart and they are joined
      # here into the type table's own spelling (AMS + DTL -> AMS-DTL).
      def type_spelling(data)
        return data[:type] unless data[:type_class]

        "#{data[:type]}#{data[:type_class]}"
      end

      # The family: the type table's printed form, or the captured spelling
      # for the families that live outside the table (the grammar's
      # legacy_type and certified_power rules).
      def type_for(spelling)
        Components::Type.new(
          abbr: Components::Type.canonical(spelling) || spelling.to_s,
        )
      end

      def apply_dash(attrs, abbr, dash)
        return unless dash

        if Components::Type::DASH_REVISION.include?(abbr)
          attrs[:revision] = dash.to_s
        else
          attrs[:number] += "-#{dash}"
        end
      end

      # A one-letter tail before a part (AMS4121J/2) or after a USCAR dash
      # revision (USCAR2-6A) has no place in the model: no SAE code has that
      # shape, and storing it in `number` would split the index bucket and
      # print a string that does not parse back. Such input is refused.
      def apply_tail(attrs, abbr, tail, part:)
        return unless tail

        tail = tail.to_s
        if !revision_letter?(abbr, tail)
          attrs[:number] += tail
        elsif part || attrs[:revision]
          refuse("a revision letter #{tail} before a part or after a " \
                 "dash revision")
        else
          attrs[:revision] = tail
        end
      end

      # The revision letter that belongs to a folded document (a supplement
      # SUP1A, an appendix APPNDX1A, a material part PT1A) is the document's
      # own revision — the same slot a tail revision takes — and is refused
      # before a part for the same reason.
      def apply_folded_revision(attrs, data, revision, what)
        return unless revision

        if data[:part]
          refuse("a #{what} revision #{revision} before a part")
        end
        attrs[:revision] = revision.to_s
      end

      # A certified-power programme code (CPGM1_07LH6_LC9): J1349 "Certified
      # Power" data, one record per certified product, so the underscored
      # code folds into `number` and every product keeps its own bucket.
      def apply_programme_code(attrs, data)
        attrs[:number] += "_#{data[:project_code]}" if data[:project_code]
      end

      # A supplement keyed on its parent (AS1339SUP1): a separate document,
      # so SUP<n> folds into `number` and keeps its own index bucket, the
      # way a lettered tail that names another document does (J1939DA).
      def apply_supplement(attrs, data)
        return unless data[:supplement]

        attrs[:number] += "SUP#{data[:supplement]}"
        apply_folded_revision(attrs, data, data[:supplement_revision],
                              "supplement")
      end

      # An appendix of the parent document (AS9000-APPNDX1): folds into
      # `number` like a supplement.
      def apply_appendix(attrs, data)
        return unless data[:appendix]

        attrs[:number] += "-APPNDX#{data[:appendix]}"
        apply_folded_revision(attrs, data, data[:appendix_revision],
                              "appendix")
      end

      # An AMS material part (AMS03_28PT1 — material 28, part 1 of AMS03,
      # printed as one glued code): folds into `number`; the part's revision
      # letter is the revision.
      def apply_material_part(attrs, data)
        return unless data[:material_number]

        attrs[:number] +=
          "_#{data[:material_number]}PT#{data[:material_part]}"
        apply_folded_revision(attrs, data, data[:material_part_revision],
                              "material part")
      end

      # A slash part with its section: ARP4102/5SECT1 is Section 1 of part 5,
      # printed glued. The section folds into `part` ("5SECT1"), which the
      # grammar's part rule reads back (section is an alternative of the
      # part's letter tail), so the render is a fixed point.
      def apply_part(attrs, data)
        return unless data[:part]

        attrs[:part] = data[:part].to_s
        attrs[:part] += "SECT#{data[:section]}" if data[:section]
        return unless data[:part_tail]

        if data[:part_tail].to_s.length == 1
          attrs[:revision] = data[:part_tail].to_s
        else
          attrs[:part] += data[:part_tail].to_s
        end
      end

      # The printed designation of a marked variant document, reconstructed
      # in the grammar's capture order: number [material_part] [appendix]
      # [dash] [supplement] [tail] [part] [amendment] "_" mark. The mark
      # prints after the revision letter, where the designation's own print
      # order cannot reach, so the whole code rides `number` and no
      # revision/part/amendment slot is set.
      def marked_designation(data)
        MARKED_SEGMENTS.each_with_object(data[:number].to_s) do |seg, code|
          key, face = seg
          code << face.call(data) if data[key]
        end
      end

      def revision_letter?(abbr, tail)
        return false unless tail.length == 1

        !(tail == "M" && Components::Type::METRIC_SUFFIX.include?(abbr))
      end

      def date_for(data)
        month = data[:month]&.to_i
        refuse("month #{data[:month]}") if month && !(1..12).cover?(month)
        # SAE's storefront prints the publication year after the stabilised
        # date (J3117/2_202209:2022). It repeats the stabilised year in
        # every one of the 2,131 catalogue rows; refuse a pair that
        # disagrees rather than silently dropping a year.
        if data[:publication_year] &&
           data[:publication_year].to_s != data[:year].to_s
          refuse("a stabilised date #{data[:year]} and publication year " \
                 "#{data[:publication_year]} that disagree")
        end

        Components::Date.new(year: data[:year].to_i, month: month)
      end

      def refuse(what)
        raise Pubid::Errors::ParseError.new(
          "SAE identifier with #{what} is not supported", nil, flavor: "sae"
        )
      end
    end
  end
end

Pubid::Sae::Builder.prepend(Pubid::Builder::AllPartsWrap)
