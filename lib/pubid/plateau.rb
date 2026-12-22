# frozen_string_literal: true

require "pubid"

module Pubid
  module Plateau
    extend Pubid::PrefixesSupport

    # Sole PLATEAU publisher token (see the parser's `publisher` rule).
    PREFIXES = ["PLATEAU"].freeze

    autoload :Builder, "#{__dir__}/plateau/builder"
    autoload :Identifier, "#{__dir__}/plateau/identifiers/base"
    autoload :Identifiers, "#{__dir__}/plateau/identifiers"
    autoload :Parser, "#{__dir__}/plateau/parser"
    autoload :PubidUrnSchema, "#{__dir__}/plateau/pubid_urn_schema"
    autoload :Renderer, "#{__dir__}/plateau/renderer"
    autoload :SupplementIdentifier, "#{__dir__}/plateau/supplement_identifier"
    autoload :UrnGenerator, "#{__dir__}/plateau/urn_generator"
    autoload :UrnParser, "#{__dir__}/plateau/urn_parser"

    def self.parse(input)
      unless input.is_a?(String)
        raise Pubid::Errors::InvalidInputError,
              Pubid::INPUT_NOT_A_STRING_MESSAGE
      end

      if input.length > Pubid::MAX_INPUT_LENGTH
        raise Pubid::Errors::InvalidInputError, Pubid::INPUT_TOO_LONG_MESSAGE
      end

      input = ::Pubid.utf8_input(input)

      # Apply legacy update_codes normalization first
      normalized = Core::UpdateCodes.apply(input, :plateau)
      parsed = Pubid::Parg::Model.bound(:plateau, normalized)
      Builder.build(parsed)
    end

    # Per-flavor format registry: inherits global formats, overrides :human
    Identifier.format_registry = FormatRegistry.new(parent: ::Pubid::Identifier.format_registry)
    Identifier.format_registry.register(:human, renderer: Plateau::Renderer)
    SupplementIdentifier.format_registry = Identifier.format_registry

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

# Register Uplateau flavor with the registry
Pubid::Registry.register(:plateau, Pubid::Plateau)
