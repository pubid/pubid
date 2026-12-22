# frozen_string_literal: true

module Pubid
  # Ractor-isolation support for the gem's process-level state (pubid#886).
  #
  # Ruby forbids a non-main Ractor from setting a class/module instance
  # variable (Ractor::IsolationError), and a class-level Hash populated on
  # the main Ractor is not shareable — reading it from another Ractor
  # raises too. The gem's lazy memos therefore live in the CURRENT
  # Ractor's local storage (Ractor.current[...]): every Ractor, the main
  # one included, computes and keeps its own copy. The gem's shared
  # constants are deep-frozen with {shareable_value}.
  module RactorSupport
    # Ractor-local slot holding the per-owner memo bags.
    STORE_SLOT = :pubid_ractor_local

    module_function

    # True in the main Ractor, and on runtimes without Ractor.
    def main_ractor?
      return true unless defined?(::Ractor)
      return ::Ractor.main? if ::Ractor.respond_to?(:main?)

      ::Ractor.current.equal?(::Ractor.main)
    end

    # The per-Ractor memo bag for +owner+ (a class or module), created on
    # first use.
    #
    # @param owner [Module] the class/module whose memo bag is wanted
    # @return [Hash]
    def store(owner)
      all = (Ractor.current[STORE_SLOT] ||= {})
      all[owner] ||= {}
    end

    # Deep-freeze +value+ and mark it shareable for non-main Ractors — the
    # form a constant read from a non-main Ractor must have.
    #
    # @param value [Object]
    # @return [Object] the shareable (frozen) value
    def shareable_value(value)
      return value unless defined?(::Ractor)

      ::Ractor.make_shareable(value)
    end
  end
end
