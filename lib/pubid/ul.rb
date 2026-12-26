# frozen_string_literal: true

require "pubid"
module Pubid
  # UL (Underwriters Laboratories) flavor (pubid#930): the bare UL
  # designation the API grammar-miss feed and UL's own catalogue print —
  # "UL 62368-1", "UL 62368-1:2020", "UL 94", "UL 746C",
  # "UL 486A-486B", "UL 60335-2-40". The ANSI/UL joint designations
  # ("ANSI/UL 4600") stay on Pubid::Ansi, which reads the UL mark as a
  # co-publisher.
  module Ul
    extend Pubid::PrefixesSupport

    # UL's own leading tokens: UL and the UL Canada mark ULC ("ULC 125", the
    # BSI storefront's Canadian UL standards). ANSI/UL comes from
    # Pubid::JOINT_PREFIXES through the ansi flavor, which owns that chain.
    PREFIXES = ["UL", "ULC"].freeze

    autoload :Builder, "#{__dir__}/ul/builder"
    autoload :Identifier, "#{__dir__}/ul/identifier"
    autoload :Identifiers, "#{__dir__}/ul/identifiers"
    autoload :Parser, "#{__dir__}/ul/parser"
    autoload :Renderer, "#{__dir__}/ul/renderer"
    autoload :UrnGenerator, "#{__dir__}/ul/urn_generator"
    autoload :UrnParser, "#{__dir__}/ul/urn_parser"
    autoload :PubidUrnSchema, "#{__dir__}/ul/pubid_urn_schema"

    # Parse a UL identifier string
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
    Identifier.format_registry.register(:human, renderer: Ul::Renderer)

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

# Register UL flavor with the registry
Pubid::Registry.register(:ul, Pubid::Ul)
