# frozen_string_literal: true

require "pubid"
module Pubid
  # ASD-STAN (ASD-STAN is the standards body of the Aerospace, Security and
  # Defence Industries Association of Europe) flavor (pubid#935): the
  # designations the ASD-STAN catalogue and the asd-europe.org pages print —
  # the prEN/EN/TR faces with their P<n> provisional editions, the S-Series
  # of IPS specifications, the ASD-STE100 specification and the SM-0001
  # safety-management series.
  module AsdStan
    extend Pubid::PrefixesSupport

    # Leading tokens an ASD-STAN identifier starts with: the organization
    # prefix and the S-Series codes the organization's own catalogue prints.
    # The S series is declared by its attested members only, never as a bare
    # "S": a one-letter prefix would claim every S-string other flavors own
    # (IALA's "S-201", IHO's "S-100", …). A member that is not listed is
    # still reachable through the exhaustive pass, because the grammar
    # accepts the general SnnnnL shape.
    PREFIXES = [
      "ASD-STAN",
      "ASD-STE100",
      "SM-0001",
      "S1000D",
      "S2000M",
      "S3000L",
      "S4000P",
      "S5000F",
      "S6000T",
      "SX000i",
      "SX001G",
      "SX005G",
    ].freeze

    autoload :Builder, "#{__dir__}/asd_stan/builder"
    autoload :Identifier, "#{__dir__}/asd_stan/identifier"
    autoload :Identifiers, "#{__dir__}/asd_stan/identifiers"
    autoload :Parser, "#{__dir__}/asd_stan/parser"
    autoload :Renderer, "#{__dir__}/asd_stan/renderer"
    autoload :UrnGenerator, "#{__dir__}/asd_stan/urn_generator"
    autoload :UrnParser, "#{__dir__}/asd_stan/urn_parser"
    autoload :PubidUrnSchema, "#{__dir__}/asd_stan/pubid_urn_schema"

    # Parse an ASD-STAN identifier string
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
    Identifier.format_registry.register(:human, renderer: AsdStan::Renderer)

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

# Register ASD-STAN flavor with the registry
Pubid::Registry.register(:asd_stan, Pubid::AsdStan)

# The plain-URN namespace alias: Pubid.parse_urn resolves "urn:asd-stan:…"
# through the registry, the same "cen" alias Pubid::CenCenelec carries.
Pubid::Registry.register(:"asd-stan", Pubid::AsdStan)
