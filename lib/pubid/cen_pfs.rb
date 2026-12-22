# frozen_string_literal: true
#
# PFS-generated flavor — DO NOT EDIT BY HAND.
# Source: definitions/cen.pfs (pfs:1) sha256:ca09c9ac3aecdb1456a42863d322ae8f1a71848994896278c46ae82cc2711fdc
# Compiler: pubid/grammar/pfs 2.0.0 (baked with parsanol 1.5.1.0)
# Regenerate: ruby scripts/pfs compile definitions/cen.pfs --as cen_pfs --ruby-out <dir>

require "pubid"

module Pubid
  # CEN/CENELEC flavor, compiled from its PFS definition
  # (pubid/pubid#706). A compiled flavor is a peer of the coded
  # flavors: same registry, same input guards, same error
  # namespace, same URN contracts.
  module CenPfs
    extend Pubid::PrefixesSupport

    PREFIXES = ["CEN", "CLC", "CENELEC", "EN", "CWA", "HD", "ES", "CR", "ENV"].freeze
    # The adopted-base dispatch hook (the §4 coded escape hatch):
    # vendored beside the generated classes — a missing hook file
    # fails loudly on the first adoption, never silently.
    autoload :AdoptedBase, "#{__dir__}/cen_pfs/adopted_base"
    autoload :Builder, "#{__dir__}/cen_pfs/builder"
    autoload :Identifier, "#{__dir__}/cen_pfs/identifier"
    autoload :Identifiers, "#{__dir__}/cen_pfs/identifiers"
    autoload :Parser, "#{__dir__}/cen_pfs/parser"
    autoload :Renderer, "#{__dir__}/cen_pfs/renderer"
    autoload :PubidUrnSchema, "#{__dir__}/cen_pfs/pubid_urn_schema"
    autoload :UrnGenerator, "#{__dir__}/cen_pfs/urn_generator"

    def self.parse(identifier)
      Identifier.parse(identifier)
    end

    Identifier.format_registry = FormatRegistry.new(parent: Identifier.format_registry)
    Identifier.format_registry.register(:human, renderer: CenPfs::Renderer)

    def self.identifier_types
      store = Pubid::RactorSupport.store(self)
      store[:identifier_types] ||= Identifiers.constants
        .filter_map { |c| begin; Identifiers.const_get(c); rescue NameError; nil; end }
        .select { |c| c.is_a?(Class) && c.singleton_methods(false).include?(:type) }
        .select { |c| c.type.is_a?(Hash) }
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

Pubid::Registry.register(:cen_pfs, Pubid::CenPfs)
