# frozen_string_literal: true

module Pubid
  # Per-flavor string formats (renderer/parser pairs), parent-chained
  # along the identifier class hierarchy.
  #
  # When lutaml-model is loaded, every registration is mirrored into
  # Lutaml::Model::FormatRegistry (the single format registry the
  # grammar-backed format machinery consumes), so pubid's string
  # formats and LML-declared formats live in one registry. pubid
  # itself does not depend on lutaml-model — the mirror is inert
  # without it.
  class FormatRegistry
    attr_reader :formats

    def initialize(parent: nil)
      @formats = {}
      @parent = parent
      @owner = nil
    end

    # Bind the identifier class that owns this registry: every {register}
    # republishes the class's shareable snapshot for non-main Ractors.
    def bind(owner)
      @owner = owner
      publish_snapshot
      self
    end

    def register(format, renderer: nil, parser: nil)
      @formats[format.to_sym] = { renderer:, parser: }
      mirror_to_model_registry(format.to_sym, renderer, parser)
      publish_snapshot
    end

    # A deep-frozen copy of this registry (with its parent chain) that a
    # non-main Ractor can read (pubid#886). The entries are renderer and
    # parser classes, which are shareable.
    def shareable_snapshot
      return self unless defined?(::Ractor)

      snapshot = self.class.new(parent: @parent&.shareable_snapshot)
      @formats.each { |format, entry| snapshot.formats[format] = entry.dup.freeze }
      ::Ractor.make_shareable(snapshot)
    end

    def renderer_for(format)
      entry = @formats[format.to_sym]
      return entry[:renderer] if entry && entry[:renderer]
      return @parent.renderer_for(format) if @parent

      nil
    end

    def parser_for(format)
      entry = @formats[format.to_sym]
      return entry[:parser] if entry && entry[:parser]
      return @parent.parser_for(format) if @parent

      nil
    end

    def registered_formats
      formats = @formats.keys
      formats |= @parent.registered_formats if @parent
      formats
    end

    def has?(format)
      @formats.key?(format.to_sym) || (@parent&.has?(format) || false)
    end

    private

    def publish_snapshot
      @owner&.publish_format_registry_snapshot!(shareable_snapshot)
    end

    def mirror_to_model_registry(format, renderer, parser)
      return unless defined?(::Lutaml::Model::FormatRegistry)
      return if ::Lutaml::Model::FormatRegistry.registered?(format)

      adapter = Class.new
      adapter.define_singleton_method(:pubid_renderer) { renderer }
      if parser
        adapter.define_singleton_method(:parse) { |data, _options = {}| parser.call(data) }
      end
      transformer = Class.new do
        define_singleton_method(:name) { "Pubid#{format.to_s.capitalize}Transform" }

        # Lutaml calls the transformer on the class (transformer_for
        # returns the registered object as-is), so the hook is a
        # singleton method.
        define_singleton_method(:data_to_model) do |_model, data, _format, _options = {}|
          data
        end
      end
      ::Lutaml::Model::FormatRegistry.register(
        format,
        mapping_class: ::Lutaml::Model::Mapping,
        adapter_class: adapter,
        transformer: transformer,
        # Both decode-failure classes wrap as InvalidFormatError here, so
        # `Identifier.from_urn` keeps its one failure shape (issue #670:
        # the umbrella raises UrnParseError where it leaked raw
        # ArgumentError, and a grammar failure is ParseError).
        error_types: [Pubid::Errors::ParseError, Pubid::Errors::UrnParseError],
      )
    end
  end
end
