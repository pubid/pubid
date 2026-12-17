# frozen_string_literal: true

module Pubid
  module CenCenelec
    # Common base class for all CEN/CENELEC identifiers. CEN/CENELEC has a split
    # hierarchy — some concrete types descend from Identifiers::Base, others from
    # SingleIdentifier — so this class is the shared parent of BOTH, making every
    # CEN/CENELEC identifier `is_a?(Pubid::CenCenelec::Identifier)` natively (and
    # giving them the shared polymorphic `from_hash`). No facade needed.
    class Identifier < ::Pubid::Identifier
      # `number`/`part`/`subpart` are declared here rather than inherited as a
      # Components::Code: CEN/CENELEC stores a bare string in every one of them.
      # This class is the shared parent of BOTH branches, so one declaration
      # here replaces the three that used to disagree (Identifiers::Base said
      # :string, SingleIdentifier inherited Code, SupplementIdentifier declared
      # Code again). Declaring here is safe because this body lives in one file
      # and is never reopened, so every subclass body opens after it has run
      # (lutaml deep-dups the parent attribute table at class-definition time).
      attribute :number, :string
      attribute :part, :string
      attribute :subpart, :string
      # The ETSI-style version suffix ("EN 302 326-2 V2.2.1")
      attribute :version, :string
      # The sheet column of a harmonization document ("HD 120 S1:2003",
      # "HD 21.11 S1:2001"): CENELEC publishes an HD in sheets and the
      # ordinal is part of the designation. Only the HD publisher carries it
      # (the builder rejects it elsewhere).
      attribute :sheet, :string
      # The printed part separator is a spelling facet: the EN face writes
      # "EN 12464-1", the CENELEC harmonization documents write both
      # "HD 60364-4-42" and the sheet series' dotted part ("HD 21.11 S1"
      # is HD 21, Part 11). Both are canonical printings of one document, so
      # it renders as captured and `==` skips it.
      attribute :part_separator, :string, default: -> { "-" }
      equality_ignored :part_separator

      # The interpretation sheet of a CEN/CENELEC deliverable (pubid#865):
      # "CLC/TS 50131-2-8:2012/IS1:2014", also printed "… IS1:2014" and
      # "… IS1-2014". The ordinal, the sheet year and the printed
      # separators; the separators are spelling facets, so the same sheet
      # written with another separator is the same identifier.
      attribute :interpretation_sheet, :string
      attribute :interpretation_sheet_year, :string
      attribute :interpretation_sheet_separator, :string, default: -> { "/" }
      attribute :interpretation_sheet_year_separator, :string, default: -> { ":" }
      equality_ignored :interpretation_sheet_separator,
                       :interpretation_sheet_year_separator

      # The draft-amendment suffix of an EN designation (pubid#866):
      # "EN 55013:2013/FprAB:2015" and "EN 55013:2013 FprAB". The draft
      # stage ("Fpr" / "pr"), the lettered amendment designator ("AB",
      # "A1") and the optional year; the separators are spelling facets.
      attribute :draft_amendment_stage, :string
      attribute :draft_amendment_number, :string
      attribute :draft_amendment_year, :string
      attribute :draft_amendment_separator, :string, default: -> { "/" }
      attribute :draft_amendment_year_separator, :string, default: -> { ":" }
      equality_ignored :draft_amendment_separator,
                       :draft_amendment_year_separator

      # A published European Norm holds no type, stage or typed stage, so a
      # nil one means "published", not "any stage": `EN 1325` is not
      # `prEN 1325`, and `EN 1991` is not `ENV 1991`. The three components
      # repeat one entry of the stage registry, so they move together.
      subset_strict :type, :stage, :typed_stage

      # The bodies that print as a publisher prefix (`CEN/TS 16931-3-1`,
      # `CLC/TR 50600`, `CEN ISO/TS 12180-1`). The `publisher` attribute also
      # holds the deliverable types `EN`, `HD`, `CR`, `CWA`, `ES` and `ENV`,
      # which are the designation itself (`EN 13256:2000`): those stay under
      # `with_publisher: false`, as `BS` does for BSI. The test reads the
      # first token only, so a joint group drops whole
      # (`CEN/CLC/ETSI/TR 101551` -> `TR 101551`).
      PUBLISHER_PREFIXES = %w[CEN CLC CENELEC].freeze

      def publisher_prefixes
        super.select do |prefix|
          PUBLISHER_PREFIXES.include?(prefix.split("/").first)
        end
      end

      # The publisher serializes as a bare string ("publisher" => "CEN"), and
      # the copublishers as a list of strings. The shared table does not do
      # this for every flavor, because IEEE has a published index whose rows
      # hold the nested {"body" => …} form.
      def self.flat_scalar_components
        super.merge(publisher: "publisher", copublishers: "copublishers")
      end

      def self.flat_scalar_fields
        super.merge(publisher: :body, copublishers: :body)
      end

      # A draft stage serializes as its typed-stage code ("stage" => "pren"),
      # as ISO ("dis") and IEC ("cd") do. The `type`, `stage` and
      # `typed_stage` components all repeat one entry of the stage registry,
      # so the code is enough, and #inflate_scalar_components rebuilds the
      # three from it. The short form is written only when the three are
      # exactly what the registry entry gives; any other combination keeps
      # the nested components, so the round trip stays exact.
      def self.compact_hash(model, hash)
        stage = model.typed_stage
        return unless stage && hash.key?("typed_stage")
        return unless model.type == stage.to_type &&
          model.stage == stage.to_stage

        hash.delete("type")
        hash.delete("typed_stage")
        hash["stage"] = stage.code.to_s
      end

      # Reads the short stage form back; see #compact_hash. The nested form
      # still reads as before.
      def self.inflate_scalar_components(data)
        data = super
        return data unless data.is_a?(::Hash) && component_attribute?(:stage)

        key = data.key?("stage") ? "stage" : :stage
        value = data[key]
        return data unless value.is_a?(::String) || value.is_a?(::Symbol)

        stage = CenCenelec.locate_stage_by_code(value)
        return data unless stage

        data = data.dup
        data.delete(key)
        data["type"] = stage.to_type.to_hash
        data["stage"] = stage.to_stage.to_hash
        data["typed_stage"] = stage.to_hash
        data
      end

      # The slug names a draft stage by its code ("en.pren.1234.2020"), so a
      # prEN, an FprEN and an EN with one number and year get three slugs.
      # The shared hook gave the type code "en" for all of them.
      def mr_type
        stage = typed_stage
        return super unless stage && stage.stage_code.to_s != "published"

        stage.code.to_s.downcase
      end

      # The CEN year rule (`:year` vs `:supplement_year`) is the shared
      # `::Pubid::Identifier#exclude` mechanism driven by `Amendment`'s and
      # `Corrigendum`'s `supplement_date_attributes` — no override needed
      # here. Detail: `lib/pubid/cen_cenelec/CLAUDE.md`'s year-rule bullet.

      def self.parse(identifier)
        unless identifier.is_a?(String)
          raise Pubid::Errors::InvalidInputError,
                Pubid::INPUT_NOT_A_STRING_MESSAGE
        end

        if identifier.length > Pubid::MAX_INPUT_LENGTH
          raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
        end

        identifier = ::Pubid.utf8_input(identifier)

        normalized = Parser.normalize_input(identifier)
        parsed = Pubid::Parg::Model.bound(:cen_cenelec, normalized)
        Builder.new.build(parsed)
      end

      private

      # "amd.1.2005" from ("amd", "1", 2005). A nil or blank segment is left
      # out, so an unnumbered "/AC:2003" gives "cor.2003", not "cor..2003".
      def mr_join_segments(*segments)
        segments.map(&:to_s).reject(&:empty?).join(".").downcase
      end
    end
  end
end
