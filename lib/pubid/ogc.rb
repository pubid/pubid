# frozen_string_literal: true

require "pubid"
module Pubid
  module Ogc
    extend Pubid::PrefixesSupport

    # OGC identifiers are digit-leading (`25-023`) and carry no publisher token
    # in the printed form. Per the PREFIXES inclusion policy, bare numeric
    # patterns are NOT listed (they would make cross-flavor routing ambiguous).
    # Instead the sole entry is the publisher token "OGC", which relaton uses to
    # route a reference to this flavor even though it is not literally present
    # in the id string.
    PREFIXES = ["OGC"].freeze

    autoload :Builder, "#{__dir__}/ogc/builder"
    autoload :Identifier, "#{__dir__}/ogc/identifier"
    autoload :Identifiers, "#{__dir__}/ogc/identifiers"
    autoload :Parser, "#{__dir__}/ogc/parser"
    autoload :Renderer, "#{__dir__}/ogc/renderer"
    autoload :UrnGenerator, "#{__dir__}/ogc/urn_generator"
    autoload :UrnParser, "#{__dir__}/ogc/urn_parser"
    autoload :PubidUrnSchema, "#{__dir__}/ogc/pubid_urn_schema"

    # Parse an OGC identifier string
    def self.parse(identifier)
      Identifier.parse(identifier)
    end

    # Per-flavor format registry: inherits global formats, overrides :human
    Identifier.format_registry = FormatRegistry.new(parent: Identifier.format_registry)
    Identifier.format_registry.register(:human, renderer: Ogc::Renderer)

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
end

# Register OGC flavor with the registry
Pubid::Registry.register(:ogc, Pubid::Ogc)
