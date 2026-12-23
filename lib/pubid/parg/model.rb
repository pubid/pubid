# frozen_string_literal: true

module Pubid
  module Parg
    # Typed model binding for one artifact entry point. The grammar declares
    # which captures bind to which attributes (its `bindings` block); this
    # module parses through those bindings — either straight into the
    # flavor's model class (`parse`) or into the builder-ready hash its
    # Builder consumes (`bound`) — so consumers never see the wire tree.
    module Model
      ALL_PARTS_SUFFIX = "(all parts)"
      ALL_PARTS_PATTERN = /\s*\(all parts\)\s*\z/

      class << self
        # Parse +input+ through the artifact's declared bindings into the
        # builder-ready attribute hash, without materializing a model. For
        # flavors whose Builder still owns type dispatch and component
        # construction: the bindings replace tree normalization, not the
        # builder. The "(all parts)" suffix keeps its contract — stripped
        # before parsing, marked on the hash for the builder's AllPartsWrap.
        def bound(flavor, input, entry: "identifier")
          ensure_bindings!(flavor, entry)
          source, all_parts = split_all_parts(input)
          hash = Artifact.for(flavor).parse_and_bind(entry, source)
          all_parts ? Backend.mark_all_parts(hash) : hash
        rescue *ENGINE_ERRORS => e
          parse_error(e, input, flavor)
        end

        # Parse +input+ into +model_class+ through the artifact's declared
        # bindings. The "(all parts)" suffix is stripped before parsing and
        # re-applied to the model, exactly as the tree backend does.
        #
        # The lutaml format registration is main-Ractor seeding: bind!
        # defines class-level state (the from_<format> singleton method and
        # the lutaml format-registry entry), which a non-main Ractor may not
        # write — Ruby 4.1 forbids modifying a class created by another
        # Ractor. A worker builds the model straight from the artifact
        # bindings, the same construction from_<format> performs (#899).
        def parse(flavor, model_class, input, entry: "identifier")
          model, all_parts =
            if Pubid::RactorSupport.main_ractor?
              register(flavor, model_class, entry)
              materialize(flavor, model_class, input)
            else
              materialize_bound(flavor, model_class, input, entry)
            end
          all_parts ? model.to_all_parts : model
        rescue *ENGINE_ERRORS => e
          parse_error(e, input, flavor)
        end

        private

        # The uniform error contract (CLAUDE.md "One error namespace"):
        # every grammar/binding failure surfaces as Pubid::Errors::ParseError
        # so `rescue Pubid::Errors::Error` stays exhaustive. Binding failures
        # raise Parsanol::PARG::BindError (< PARG::Error, NOT ParseFailed) —
        # left unrescued it escaped Pubid.parse raw (issue #646).
        def parse_error(error, input, flavor)
          raise Pubid::Errors::ParseError.new(
            error.message,
            nil,
            input: input,
            flavor: Backend.registered_name(flavor),
          )
        end

        def materialize(flavor, model_class, input)
          source, all_parts = split_all_parts(input)
          [model_class.public_send(:"from_#{format_for(flavor)}", source),
           all_parts]
        end

        # The non-main-Ractor counterpart of {materialize}: build the model
        # from the artifact bindings without registering a lutaml format.
        def materialize_bound(flavor, model_class, input, entry)
          source, all_parts = split_all_parts(input)
          [model_class.new(Artifact.for(flavor).parse_and_bind(entry, source)),
           all_parts]
        end

        def split_all_parts(input)
          all_parts = input.end_with?(ALL_PARTS_SUFFIX)
          [all_parts ? input.sub(ALL_PARTS_PATTERN, "") : input, all_parts]
        end

        # The registered formats and the bind mutex live in the per-Ractor
        # store (pubid#886): a class-level Hash/Mutex cannot be read from
        # a non-main Ractor (Ractor::IsolationError).
        def register(flavor, model_class, entry)
          format = format_for(flavor)
          store = Pubid::RactorSupport.store(self)
          registered = (store[:registered] ||= {})
          mutex = (store[:mutex] ||= Mutex.new)
          mutex.synchronize do
            return if registered[format] == model_class

            ensure_bindings!(flavor, entry)
            bind!(flavor, model_class, format, entry)
            registered[format] = model_class
          end
        end

        def bind!(flavor, model_class, format, entry)
          Parsanol::PARG::Lutaml.register(
            model_class,
            format_name: format,
            artifact: Artifact.path_for(flavor),
            entry: entry,
            tables_dir: Artifact::TABLES_DIR,
          )
        end

        def ensure_bindings!(flavor, entry)
          return unless Artifact.for(flavor).bindings(entry).empty?

          raise Pubid::Errors::ParseError,
                "PG artifact for #{flavor} declares no bindings " \
                "for entry #{entry}"
        end

        def format_for(flavor)
          :"pg_#{flavor}"
        end
      end
    end
  end
end
