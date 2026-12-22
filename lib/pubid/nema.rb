# frozen_string_literal: true

require "pubid"
module Pubid
  # NEMA (National Electrical Manufacturers Association) flavor (pubid#863):
  # the designations the NEMA Standards Store and the ANSI co-publisher
  # fixtures print — "NEMA MG 10070-2026", "ANSI NEMA MW 01000-2025",
  # "ANSI/NEMA C78.377-2017 (R2024)", "ANSI/ASHRAE/NEMA Standard 201-2016
  # (RA2020)".
  module Nema
    extend Pubid::PrefixesSupport

    # Leading tokens a NEMA identifier starts with: the NEMA mark itself and
    # the store's space form "ANSI NEMA ...". The slash joint form
    # ANSI/NEMA comes from Pubid::JOINT_PREFIXES.
    PREFIXES = ["NEMA", "ANSI NEMA"].freeze

    autoload :Builder, "#{__dir__}/nema/builder"
    autoload :Identifier, "#{__dir__}/nema/identifier"
    autoload :Identifiers, "#{__dir__}/nema/identifiers"
    autoload :Parser, "#{__dir__}/nema/parser"
    autoload :Renderer, "#{__dir__}/nema/renderer"
    autoload :UrnGenerator, "#{__dir__}/nema/urn_generator"
    autoload :UrnParser, "#{__dir__}/nema/urn_parser"
    autoload :PubidUrnSchema, "#{__dir__}/nema/pubid_urn_schema"

    # Parse a NEMA identifier string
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
    Identifier.format_registry.register(:human, renderer: Nema::Renderer)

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

# Register NEMA flavor with the registry
Pubid::Registry.register(:nema, Pubid::Nema)
