# frozen_string_literal: true

module Pubid
  module Aami
    # Base class for every AAMI identifier AND the flavor's parse entry
    # point. The concrete type (Identifiers::Standard) descends from it, so
    # a parsed AAMI id is an instance of Pubid::Aami::Identifier.
    class Identifier < ::Pubid::Identifier
      # The series AAMI publishes a document under: TIR (technical
      # information report), CR (consensus report), ST (standard), RT, HIT,
      # NS, the small EQ/BE/PC families, or the joint "Guide". Absent on the
      # bare numbers of the joint IEC/ISO documents ("AAMI/IEC
      # 80001-1:2010").
      attribute :series, :string

      # The number, with the dash-joined parts AAMI prints ("80001-2-7",
      # "124-2"). One attribute: the parts are the designation, not a
      # separate facet, and every part is its own document in AAMI's
      # catalogue.
      attribute :number, :string

      # The edition year, after a colon. A plain string, as AMCA and ASHRAE
      # model their years.
      attribute :year, :string

      # The reaffirmation year: the "(2016)" of "AAMI TIR30:2011 (2016)",
      # the "(R)2025" of "AAMI TIR24:1999(R)2025". The mark names a
      # different edition of the record, so it is identity.
      attribute :reaffirmation, :string

      # "PS" — the performance-specification printing of a document, printed
      # "(PS)" ("AAMI HIT1000-4(PS):2020").
      attribute :ps_marker, :string

      # The ANSI accreditation chain before the mark ("ANSI/AAMI ...",
      # "ANSI/AAMI/IEC ..."). A collection of its own, not a copublisher: the
      # chain prints BEFORE the publisher while AAMI's partners print after it
      # ("AAMI/IEC TIR80001-2-7:2014"), and one list cannot carry both orders.
      attribute :accreditors, Components::Publisher, collection: true

      # The store's amendment chain, in printed order: "…:2006 & A1:2013 &
      # A2:2021", "…:2016/A1:2019", "…/(R)2021+AMD1:2020". AAMI prints an
      # amendment as a tail on the base designation, so each is a component
      # of this identifier rather than a document of its own.
      attribute :amendments, Aami::Components::Amendment, collection: true

      # The printing variant the store appends in parens: the tracked
      # redline, the consolidated text, the print edition. It names a
      # different printing of the same document.
      attribute :variant, :string

      # The MOD adoption note the store prints in parens ("ISO
      # 15883-2:2006 MOD"): a relation to the adopted document, carried as
      # the store prints it.
      attribute :adoption, :string

      # A corrigendum the store names in words ("Corrigendum 1").
      attribute :corrigendum, :string

      # The store's prose annotation naming the amendments a consolidated
      # printing carries ("w/ AMDs A1:2020, A2:2020, A3:2020, A4:2020").
      attribute :amendments_note, :string

      # The register's "[HISTORICAL]" tag on a withdrawn designation. It
      # describes the record's currency, not a different document.
      attribute :historical, :string

      # The three tails the pubid-scheme URN rides as spelling facets: the
      # MOD adoption note, the store's prose amendment annotation and the
      # register's currency tag. A relation, prose about the amendments and a
      # record's currency do not identify a document, so equality skips them
      # (issue #656).
      equality_ignored :adoption, :amendments_note, :historical

      # The publisher is always AAMI; the partners of a joint publication
      # (IEC, ISO, UL) ride the inherited `copublishers` collection.
      attribute :publisher, Components::Publisher, default: -> {
        Components::Publisher.new(body: "AAMI")
      }

      def self.reaffirmation_attributes
        %i[reaffirmation]
      end

      # Parse an AAMI identifier string into an identifier object
      # @param identifier [String] the AAMI identifier string
      # @return [Identifier] the concrete identifier type
      # @raise [Pubid::Errors::InvalidInputError] when the input exceeds the
      #   maximum length
      # @raise [Pubid::Errors::ParseError] when parsing fails
      def self.parse(identifier)
        unless identifier.is_a?(String)
          raise Pubid::Errors::InvalidInputError,
                Pubid::INPUT_NOT_A_STRING_MESSAGE
        end

        if identifier.length > Pubid::MAX_INPUT_LENGTH
          raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
        end

        identifier = ::Pubid.utf8_input(identifier)

        parsed = Pubid::Parg::Model.bound(:aami, preparse(identifier))
        Builder.build(parsed)
      end

      # The AAMI deposit's residual title spellings (relaton-data-aami#1):
      # the deposit prints the performance-specification mark with a space
      # before it and a corrigendum in words before its base designation,
      # where the grammar reads the mark unspaced and the corrigendum as a
      # tail. Both fold onto the grammar's form — a normalising parse whose
      # hash equals the canonical form's.
      #
      # - `AAMI HIT1000-3 (PS):2019` -> `AAMI HIT1000-3(PS):2019`
      # - `Corrigendum 1 to ANSI/AAMI EQ110:2024` ->
      #   `ANSI/AAMI EQ110:2024 Corrigendum 1`
      PS_SPACE = /\s+(?=\(PS\))/
      CORRIGENDUM_PREFIX = /\ACorrigendum (\d+) to (.+)\z/

      def self.preparse(identifier)
        identifier = identifier.gsub(PS_SPACE, "")
        identifier.sub(CORRIGENDUM_PREFIX, '\2 Corrigendum \1')
      end

      def to_s(**opts)
        render(format: :human, **opts)
      end

      # The edition year is a plain string, not the inherited
      # Components::Date, so the default mr_year hook (which reads date)
      # found nothing.
      def mr_year
        year&.to_s
      end

      # The document type in the MR/slug: "standard".
      def mr_type
        self.class.respond_to?(:type) ? self.class.type[:key]&.to_s : nil
      end

      # The publisher group, joined as the printed face writes it and made
      # filename-safe: "aami" or "aami-iec".
      def mr_publisher
        group = Array(accreditors).map { |c| c.to_s.downcase.tr("/", "-") }
        group += Array(copublishers).map { |c| c.to_s.downcase.tr("/", "-") }
        group << publisher.to_s.downcase
        group.reject(&:empty?).join("-")
      end

      # The series and the (PS) mark are identity and must reach the slug:
      # "tir-30" against "st-30", and "-ps" against the plain printing. So
      # must the tails that name another document or printing — an amendment,
      # a printing variant, a corrigendum — or two store rows would share one
      # filename.
      def mr_number_with_part
        joined = [series&.to_s&.downcase, number&.to_s].compact.join("-")
        joined += "-ps" if ps_marker
        joined += mr_tail
        joined.empty? ? nil : joined
      end

      private

      # The slug suffix the tails add, in printed order.
      def mr_tail
        tail = +""
        Array(amendments).each do |a|
          tail += "-#{a.kind.to_s.downcase}#{a.number}"
        end
        tail += mr_slug_part(variant)
        tail += mr_slug_part(corrigendum)
        tail
      end

      def mr_slug_part(value)
        value ? "-#{value.to_s.downcase.tr(' ', '-')}" : ""
      end
    end
  end
end
