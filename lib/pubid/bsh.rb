# frozen_string_literal: true

require "pubid"

module Pubid
  # BSH (Bundesamt für Seeschifffahrt und Hydrographie) publication
  # identifiers. The BSH-Nr. is a numeric publication number printed with
  # the publisher token, e.g. "BSH 20061" (Nordsee-Handbuch, südöstlicher
  # Teil). The same number is the primary docidentifier in relaton-data-bsh.
  module Bsh
    extend Pubid::PrefixesSupport

    PREFIXES = ["BSH"].freeze

    autoload :Builder, "#{__dir__}/bsh/builder"
    autoload :Identifier, "#{__dir__}/bsh/identifier"
    autoload :Identifiers, "#{__dir__}/bsh/identifiers"
    autoload :Parser, "#{__dir__}/bsh/parser"
    autoload :Renderer, "#{__dir__}/bsh/renderer"
    autoload :UrnGenerator, "#{__dir__}/bsh/urn_generator"
    autoload :UrnParser, "#{__dir__}/bsh/urn_parser"
    autoload :PubidUrnSchema, "#{__dir__}/bsh/pubid_urn_schema"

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

    Identifier.format_registry = FormatRegistry.new(parent: ::Pubid::Identifier.format_registry)
    Identifier.format_registry.register(:human, renderer: Bsh::Renderer)

    def self.identifier_types
      store = Pubid::RactorSupport.store(self)
      store[:identifier_types] ||= Identifiers.constants
        .filter_map do |c|
          klass = Identifiers.const_get(c)
          klass if klass.is_a?(Class) && klass.singleton_methods(false).include?(:type) &&
            klass.type.is_a?(Hash)
        rescue NameError
          nil
        end
    end

    def self.all_typed_stages
      store = Pubid::RactorSupport.store(self)
      store[:all_typed_stages] ||= identifier_types.flat_map do |klass|
        klass.const_defined?(:TYPED_STAGES) ? klass.const_get(:TYPED_STAGES) : []
      end
    end

    def self.locate_type(code)
      identifier_types.find { |t| t.type[:key].to_s == code.to_s }
    end

    def self.locate_stage(abbr)
      abbr_str = abbr.to_s.upcase
      all_typed_stages.find { |s| s.abbr.any? { |a| a.to_s.upcase == abbr_str } }
    end
  end
end

Pubid::Registry.register(:bsh, Pubid::Bsh)
