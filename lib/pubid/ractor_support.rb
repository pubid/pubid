# frozen_string_literal: true

module Pubid
  # Ractor-isolation support for the gem's process-level state (pubid#886,
  # #899), after a two-tier Context architecture:
  #
  # * GLOBAL READ-ONLY content can be shared. A table derived from immutable
  #   content (registries, schema tables, lookup maps) is built on the main
  #   Ractor and published as a shareable snapshot ({shareable_value}); every
  #   Ractor reads the same object.
  # * CONTEXT information is likely not to be shared unless explicitly
  #   useful and safe. A lazy memo lives per Ractor ({store}): on the main
  #   Ractor in an ivar of the owning module (collected with it), in a worker
  #   Ractor in that Ractor's local storage (Ractor.current[...]). A worker
  #   that arrives before a snapshot exists builds its own copy there.
  #
  # Ruby forbids a non-main Ractor from setting a class/module instance
  # variable (Ractor::IsolationError), and a class-level Hash populated on
  # the main Ractor is not shareable — reading it from another Ractor
  # raises too. The gem's shared constants are deep-frozen with
  # {shareable_value}.
  module RactorSupport
    # Ractor-local slot holding the worker Ractors' per-owner memo bags.
    STORE_SLOT = :pubid_ractor_local

    # Mixed into an owner (via {store}) whose memo bag lives on the main
    # Ractor: the bag is a plain ivar of the owner, so it is collected with
    # it. (A global table keyed by the owner would root every class that
    # ever took a memo — anonymous subclasses would never be collected.)
    module OwnerStore
      def __pubid_ractor_store__
        @__pubid_ractor_store__ ||= {}
      end
    end

    module_function

    # True in the main Ractor, and on runtimes without Ractor.
    def main_ractor?
      return true unless defined?(::Ractor)
      return ::Ractor.main? if ::Ractor.respond_to?(:main?)

      ::Ractor.current.equal?(::Ractor.main)
    end

    # The memo bag for +owner+ (a class or module), created on first use:
    # the owner's own ivar on the main Ractor, a Ractor-local slot in a
    # worker Ractor.
    #
    # @param owner [Module] the class/module whose memo bag is wanted
    # @return [Hash]
    def store(owner)
      if main_ractor?
        owner.extend(OwnerStore) unless owner.is_a?(OwnerStore)
        owner.__pubid_ractor_store__
      else
        all = (Ractor.current[STORE_SLOT] ||= {})
        all[owner] ||= {}
      end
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
