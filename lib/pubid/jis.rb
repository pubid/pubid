# frozen_string_literal: true

require "pubid"
module Pubid
  module Jis
    extend Pubid::PrefixesSupport

    # The JIS publisher token, and WES, the root of a Japan Welding
    # Engineering Society id (the grammar's `wes_identifier` rule). Document
    # types (TR/TS) follow the JIS prefix and are excluded.
    PREFIXES = ["JIS", "WES"].freeze

    autoload :Builder, "#{__dir__}/jis/builder"
    autoload :Identifier, "#{__dir__}/jis/identifier"
    autoload :Identifiers, "#{__dir__}/jis/identifiers"
    autoload :Parser, "#{__dir__}/jis/parser"
    autoload :Renderer, "#{__dir__}/jis/renderer"
    autoload :SingleIdentifier, "#{__dir__}/jis/single_identifier"
    autoload :SupplementIdentifier, "#{__dir__}/jis/supplement_identifier"
    autoload :UrnGenerator, "#{__dir__}/jis/urn_generator"
    autoload :UrnParser, "#{__dir__}/jis/urn_parser"
    autoload :PubidUrnSchema, "#{__dir__}/jis/pubid_urn_schema"

    # Parse a JIS identifier string
    def self.parse(identifier)
      Identifier.parse(identifier)
    end

    # Per-flavor format registry: inherits global formats, overrides :human
    Identifier.format_registry = FormatRegistry.new(parent: Identifier.format_registry)
    Identifier.format_registry.register(:human, renderer: Jis::Renderer)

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

# Register JIS flavor with the registry
Pubid::Registry.register(:jis, Pubid::Jis)
