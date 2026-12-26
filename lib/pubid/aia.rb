# frozen_string_literal: true

require "pubid"
module Pubid
  # AIA (Aerospace Industries Association) flavor (pubid#936): the National
  # Aerospace Standards program and the AIA publications — the designators
  # aia-aerospace.org/standards and the monthly NAS/NASM mailings print:
  # "NAS 1149", "NASM 24665", "MS 24665RevA", "NAS9300-003", "NAS1121-NAS1128",
  # "SGC-1", "AIA R-017", "AIA-07500-001", "AIA/NAS 979".
  module Aia
    extend Pubid::PrefixesSupport

    # Leading tokens an AIA identifier starts with: the association mark and
    # the series tokens of the NAS program. "NA" is shared with BSI's
    # national annex ("NA to BS EN …"), which this flavor's grammar rejects —
    # a series token must be followed by a number.
    PREFIXES = ["AIA", "NAS", "NASM", "NAM", "NA", "MS", "SGC"].freeze

    autoload :Builder, "#{__dir__}/aia/builder"
    autoload :Identifier, "#{__dir__}/aia/identifier"
    autoload :Identifiers, "#{__dir__}/aia/identifiers"
    autoload :Parser, "#{__dir__}/aia/parser"
    autoload :Renderer, "#{__dir__}/aia/renderer"
    autoload :UrnGenerator, "#{__dir__}/aia/urn_generator"
    autoload :UrnParser, "#{__dir__}/aia/urn_parser"
    autoload :PubidUrnSchema, "#{__dir__}/aia/pubid_urn_schema"

    # Parse an AIA identifier string
    def self.parse(identifier)
      unless identifier.is_a?(String)
        raise Pubid::Errors::InvalidInputError,
              Pubid::INPUT_NOT_A_STRING_MESSAGE
      end

      if identifier.length > Pubid::MAX_INPUT_LENGTH
        raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
      end

      identifier = ::Pubid.utf8_input(identifier)

      Identifier.parse(identifier)
    end

    # Per-flavor format registry: inherits global formats, overrides :human
    Identifier.format_registry = FormatRegistry.new(parent: Identifier.format_registry)
    Identifier.format_registry.register(:human, renderer: Aia::Renderer)

    # Auto-discover all identifier types from the Identifiers namespace
    def self.identifier_types
      store = Pubid::RactorSupport.store(self)
      store[:identifier_types] ||= Identifiers.constants
        .filter_map { |c| begin; Identifiers.const_get(c); rescue NameError; nil; end }
        .select { |c| c.is_a?(Class) && c.singleton_methods(false).include?(:type) }
        .select { |c| c.type.is_a?(Hash) }
    end

    # Build typed stage index from identifier types
    def self.all_typed_stages
      store = Pubid::RactorSupport.store(self)
      store[:all_typed_stages] ||= identifier_types.flat_map do |klass|
        if klass.const_defined?(:TYPED_STAGES)
          klass.const_get(:TYPED_STAGES)
        else
          []
        end
      end
    end

    # Lookup: type code -> identifier class
    def self.locate_type(code)
      identifier_types.find { |t| t.type[:key].to_s == code.to_s }
    end

    # Lookup: abbreviation -> typed stage
    def self.locate_stage(abbr)
      abbr_str = abbr.to_s.upcase
      all_typed_stages.find { |s| s.abbr.any? { |a| a.to_s.upcase == abbr_str } }
    end
  end
end

# Register AIA flavor with the registry
Pubid::Registry.register(:aia, Pubid::Aia)
