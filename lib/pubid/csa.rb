# frozen_string_literal: true

require "pubid"
module Pubid
  module Csa
    extend Pubid::PrefixesSupport

    # The CSA publisher token and the CAN/ national-mark face the CSA Store
    # prints a Canadian adoption with (pubid#940); both lead a CSA
    # designation, with the designator spaced or glued behind a hyphen.
    PREFIXES = ["CSA", "CAN/CSA"].freeze

    autoload :Builder, "#{__dir__}/csa/builder"
    autoload :Identifier, "#{__dir__}/csa/identifier"
    autoload :Identifiers, "#{__dir__}/csa/identifiers"
    autoload :Parser, "#{__dir__}/csa/parser"
    autoload :Renderer, "#{__dir__}/csa/renderer"
    autoload :SingleIdentifier, "#{__dir__}/csa/single_identifier"
    autoload :UrnGenerator, "#{__dir__}/csa/urn_generator"
    autoload :UrnParser, "#{__dir__}/csa/urn_parser"
    autoload :WrapperIdentifier, "#{__dir__}/csa/wrapper_identifier"
    autoload :CompositeIdentifier, "#{__dir__}/csa/composite_identifier"
    autoload :Components, "#{__dir__}/csa/components"
    autoload :PubidUrnSchema, "#{__dir__}/csa/pubid_urn_schema"

    def self.parse(identifier_string)
      unless identifier_string.is_a?(String)
        raise Pubid::Errors::InvalidInputError,
              Pubid::INPUT_NOT_A_STRING_MESSAGE
      end

      if identifier_string.length > Pubid::MAX_INPUT_LENGTH
        raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
      end

      identifier_string = ::Pubid.utf8_input(identifier_string)

      Identifier.parse(identifier_string)
    end

    # Auto-discover all identifier types from the Identifiers namespace
    # @return [Array<Class>] identifier classes that define a self.type Hash
    def self.identifier_types
      store = Pubid::RactorSupport.store(self)
      store[:identifier_types] ||= Identifiers.constants
        .filter_map { |c| begin; Identifiers.const_get(c); rescue NameError; nil; end }
        .select { |c| c.is_a?(Class) && c.singleton_methods(false).include?(:type) }
        .select { |c| c.type.is_a?(Hash) }
    end

    # Build typed stage index from identifier types
    # @return [Array<Pubid::Components::TypedStage>] all typed stages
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
    # @param code [String, Symbol] the type key to find
    # @return [Class, nil] the matching identifier class
    def self.locate_type(code)
      identifier_types.find { |t| t.type[:key].to_s == code.to_s }
    end

    # Lookup: abbreviation -> typed stage
    # @param abbr [String, Symbol] the abbreviation to find
    # @return [Pubid::Components::TypedStage, nil] the matching typed stage
    def self.locate_stage(abbr)
      abbr_str = abbr.to_s.upcase
      all_typed_stages.find { |s| s.abbr.any? { |a| a.to_s.upcase == abbr_str } }
    end
  end

  # Register this flavor with the Pubid registry
end

# Register Ucsa flavor with the registry
Pubid::Registry.register(:csa, Pubid::Csa)

# Per-flavor format registry: inherits global formats, overrides :human
Pubid::Csa::SingleIdentifier.format_registry = Pubid::FormatRegistry.new(parent: Pubid::Identifier.format_registry)
Pubid::Csa::SingleIdentifier.format_registry.register(:human, renderer: Pubid::Csa::Renderer)
