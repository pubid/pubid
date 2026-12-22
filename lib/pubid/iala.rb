# frozen_string_literal: true

require "pubid"
module Pubid
  module Iala
    extend Pubid::PrefixesSupport

    # Sole IALA publisher token (see the parser's `publisher` rule).
    PREFIXES = ["IALA"].freeze

    autoload :Builder,      "#{__dir__}/iala/builder"
    autoload :Identifier,   "#{__dir__}/iala/identifier"
    autoload :Identifiers,  "#{__dir__}/iala/identifiers"
    autoload :Parser,       "#{__dir__}/iala/parser"
    autoload :Renderer,     "#{__dir__}/iala/renderer"
    autoload :UrnGenerator, "#{__dir__}/iala/urn_generator"
    autoload :UrnParser,    "#{__dir__}/iala/urn_parser"
    autoload :PubidUrnSchema, "#{__dir__}/iala/pubid_urn_schema"

    # Parse an IALA identifier string into an identifier object.
    # @param identifier [String] The IALA identifier string to parse
    # @return [Pubid::Iala::Identifier]
    def self.parse(identifier)
      Identifier.parse(identifier)
    end

    # Per-flavor format registry: inherits global formats, overrides :human
    Identifier.format_registry = FormatRegistry.new(parent: ::Pubid::Identifier.format_registry)
    Identifier.format_registry.register(:human, renderer: Iala::Renderer)

    # Auto-discover all identifier types from the Identifiers namespace.
    # @return [Array<Class>] identifier classes (Pubid::Identifier subclasses)
    def self.identifier_types
      store = Pubid::RactorSupport.store(self)
      store[:identifier_types] ||= Identifiers.constants
        .filter_map { |c| begin; Identifiers.const_get(c); rescue NameError; nil; end }
        .select { |c| c.is_a?(Class) && c < Pubid::Identifier }
        .reject { |c| c == Identifier }
    end

    # Build typed stage index from identifier types
    # @return [Array<Pubid::Components::TypedStage>]
    def self.all_typed_stages
      store = Pubid::RactorSupport.store(self)
      store[:all_typed_stages] ||= identifier_types.flat_map do |klass|
        klass.const_defined?(:TYPED_STAGES) ? klass.const_get(:TYPED_STAGES) : []
      end
    end

    # Lookup: type code -> identifier class
    # @param code [String, Symbol]
    # @return [Class, nil]
    def self.locate_type(code)
      identifier_types.find { |t| t.type[:key].to_s == code.to_s }
    end

    # Lookup: abbreviation -> typed stage
    # @param abbr [String, Symbol]
    # @return [Pubid::Components::TypedStage, nil]
    def self.locate_stage(abbr)
      abbr_str = abbr.to_s.upcase
      all_typed_stages.find { |s| s.abbr.any? { |a| a.to_s.upcase == abbr_str } }
    end

    # Look up an identifier class by its IALA type letter (S, R, G, M,
    # C, X, P, GA) or a class-declared alias of one (GeneralAssembly
    # answers to the legacy "A" session letter). A class with no letter
    # (Publication, the codeless form) is not in this table.
    # @param letter [String]
    # @return [Class<Identifier>]
    def self.identifier_klass_for_type_letter(letter)
      store = Pubid::RactorSupport.store(self)
      store[:by_letter] ||= identifier_types.flat_map do |klass|
        ([klass.type[:short]] + Array(klass.type_letter_aliases))
          .compact.map { |l| [l, klass] }
      end.to_h
      store[:by_letter].fetch(letter.to_s.upcase)
    end
  end
end

Pubid::Registry.register(:iala, Pubid::Iala)
