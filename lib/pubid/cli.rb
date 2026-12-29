# frozen_string_literal: true

require "json"
require "optparse"

module Pubid
  # The command-line front end (`exe/pubid`, issue #979): parse, urn,
  # detect, flavors and batch over the same engine and flavor registry
  # the Ruby library exposes. Exit codes and JSON shapes follow the Rust
  # CLI (`pubid` crate, `crates/pubid-core/src/bin/pubid.rs`) where the
  # Ruby engine has the matching surface:
  #
  #   0  parse_ok
  #   1  invalid: the flavor rejected the input, or `urn` named a flavor
  #      that emits no URN for this identifier
  #   2  unknown_flavor: the named flavor is not registered, or a usage
  #      error
  #
  # Nothing here re-implements parsing: every command calls `Pubid.parse`
  # or the named flavor module's `.parse`, and the report is read from the
  # identifier's own `to_hash` / `to_s` / `to_urn`.
  module Cli
    EXIT_OK = 0
    EXIT_INVALID = 1
    EXIT_UNKNOWN_FLAVOR = 2

    # The testsuite's flavor-directory name -> registry key for the one
    # mismatched spelling (the same mapping as the testsuite export tool
    # and the benchmark probe's `REGISTRY_KEYS`).
    FLAVOR_ALIASES = { "tgpp" => "3gpp" }.freeze

    USAGE = <<~USAGE
      Usage: pubid <command> [options]

      Commands:
        parse <identifier> [--flavor FLAVOR] [--json]   Parse one identifier and print its canonical forms
        urn <identifier> [--flavor FLAVOR] [--json]     Emit the URN form of one identifier
        detect <identifier> [--json]                    List the flavors that accept the identifier
        flavors                                         List the registered flavors
        batch                                           Parse a JSONL stream of {id, input, flavor} rows from stdin

      Options:
        --flavor FLAVOR   Parse through this flavor only
        --json            Emit machine-readable JSON
        -h, --help        Show this help
        -v, --version     Show the version

      Exit codes: 0 parse_ok, 1 invalid, 2 unknown_flavor or usage error
    USAGE

    # Run one CLI invocation.
    #
    # @param argv [Array<String>] the arguments after the program name
    # @param out [IO] the result stream
    # @param err [IO] the diagnostic stream
    # @param input [IO] the batch stream (stdin by default)
    # @return [Integer] the process exit code
    def self.run(argv, out: $stdout, err: $stderr, input: $stdin)
      args = argv.dup
      command = args.shift
      case command
      when nil
        err.puts(USAGE)
        EXIT_UNKNOWN_FLAVOR
      when "-h", "--help", "help"
        out.puts(USAGE)
        EXIT_OK
      when "-v", "--version", "version"
        out.puts("pubid #{version}")
        EXIT_OK
      when "parse"
        run_parse(args, out, err)
      when "urn"
        run_urn(args, out, err)
      when "detect"
        run_detect(args, out, err)
      when "flavors"
        run_flavors(out)
      when "batch"
        run_batch(input, out)
      else
        err.puts("pubid: unknown command #{command.inspect}")
        err.puts(USAGE)
        EXIT_UNKNOWN_FLAVOR
      end
    end

    # The gem version, from the activated gem spec when the gem is
    # installed. `Pubid::VERSION` alone is not enough: `require "pubid"`
    # does not load `pubid/version`, so the constant is undefined in an
    # installed gem's executable (only Bundler's gemspec load defines it
    # during development).
    #
    # @return [String]
    def self.version
      spec = Gem.loaded_specs["pubid"]
      return spec.version.to_s if spec

      defined?(Pubid::VERSION) ? Pubid::VERSION.to_s : "unknown"
    end

    # `pubid parse <identifier> [--flavor F] [--json]`
    # @api private
    def self.run_parse(args, out, err)
      opts, rest, parser, error = parse_args(args, "parse", flavor: true)
      return fail(err, error) if error
      return help(out, parser) if opts[:help]

      input = identifier_argument(rest)
      if input.nil?
        return fail(err, "pubid parse: an identifier argument is required", 
                    EXIT_UNKNOWN_FLAVOR)
      end

      id, code, message = parse_input(input, opts[:flavor])
      return fail(err, message, code) if id.nil?

      report = report_for(input, id)
      if opts[:json]
        out.puts(JSON.pretty_generate(report))
      else
        out.puts("flavor: #{report['flavor']}")
        out.puts("human:  #{report['human']}")
        out.puts("urn:    #{report['urn'] || '(none)'}")
        out.puts("hash:   #{JSON.generate(report['hash'])}")
      end
      EXIT_OK
    end

    # `pubid urn <identifier> [--flavor F] [--json]`
    # @api private
    def self.run_urn(args, out, err)
      opts, rest, parser, error = parse_args(args, "urn", flavor: true)
      return fail(err, error) if error
      return help(out, parser) if opts[:help]

      input = identifier_argument(rest)
      if input.nil?
        return fail(err, "pubid urn: an identifier argument is required", 
                    EXIT_UNKNOWN_FLAVOR)
      end

      id, code, message = parse_input(input, opts[:flavor])
      return fail(err, message, code) if id.nil?

      report = report_for(input, id)
      if opts[:json]
        out.puts(JSON.pretty_generate(
                   "input" => input,
                   "flavor" => report["flavor"],
                   "type" => report["type"],
                   "urn" => report["urn"],
                   "urn_scheme" => report["urn_scheme"],
                 ))
      end

      urn = report["urn"]
      if urn.nil?
        err.puts("flavor #{report['flavor']} emits no URN for this " \
                 "identifier (#{report['type']})")
        return EXIT_INVALID
      end
      out.puts(urn) unless opts[:json]
      EXIT_OK
    end

    # `pubid detect <identifier> [--json]`
    # @api private
    def self.run_detect(args, out, err)
      opts, rest, parser, error = parse_args(args, "detect", flavor: false)
      return fail(err, error) if error
      return help(out, parser) if opts[:help]

      input = identifier_argument(rest)
      if input.nil?
        return fail(err, "pubid detect: an identifier argument is required", 
                    EXIT_UNKNOWN_FLAVOR)
      end

      hits = accepting_flavors(input)
      if opts[:json]
        out.puts(JSON.pretty_generate(hits))
      elsif hits.empty?
        out.puts("(none)")
      else
        hits.each { |flavor| out.puts(flavor) }
      end
      EXIT_OK
    end

    # `pubid flavors`
    # @api private
    def self.run_flavors(out)
      Pubid.eager_load_flavors!
      Pubid::Registry.flavor_names.each { |name| out.puts(name) }
      EXIT_OK
    end

    # `pubid batch` — JSONL stdin -> JSONL stdout, one line per row:
    # `{"id": ..., "ok": true, "report": {...}}` or `{"id": ..., "ok": false}`.
    # A row is `{"id": ..., "input": "...", "flavor": "..."}` (the flavor is
    # optional: without it the row goes through `Pubid.parse`).
    # @api private
    def self.run_batch(input, out)
      Pubid.eager_load_flavors!
      input.each_line do |line|
        line = line.strip
        next if line.empty?

        row = begin
          JSON.parse(line)
        rescue JSON::ParserError
          next
        end
        next unless row.is_a?(Hash)

        id = row["id"]
        text = row["input"].to_s
        parsed, = parse_input(text, row["flavor"])
        if parsed
          out.puts(JSON.generate("id" => id, "ok" => true, 
                                 "report" => report_for(text, parsed)))
        else
          out.puts(JSON.generate("id" => id, "ok" => false))
        end
        out.flush
      end
      EXIT_OK
    end

    # The flavors whose module parses +input+, sorted by canonical name.
    #
    # @param input [String]
    # @return [Array<String>]
    def self.accepting_flavors(input)
      Pubid.eager_load_flavors!
      seen = {}.compare_by_identity
      hits = []
      Pubid::Registry.flavors.each do |name, mod|
        next if seen[mod]
        next unless mod.respond_to?(:parse)

        seen[mod] = true
        begin
          mod.parse(input)
          hits << (Pubid::Registry.canonical_name(mod) || name)
        rescue StandardError
          nil
        end
      end
      hits.sort
    end

    # Parse +input+ through +flavor+ (or auto-detect when nil).
    #
    # @return [Array(Object, nil, nil), Array(nil, Integer, String)]
    #   `[identifier, nil, nil]` on success; `[nil, exit_code, message]`
    #   on failure.
    def self.parse_input(input, flavor)
      if flavor
        mod = resolve_flavor(flavor)
        if mod.nil?
          return [nil, EXIT_UNKNOWN_FLAVOR,
                  unknown_flavor_message(flavor)]
        end

        [mod.parse(input), nil, nil]
      else
        [Pubid.parse(input), nil, nil]
      end
    rescue Pubid::Errors::Error => e
      [nil, EXIT_INVALID, e.message]
    end

    # The registered flavor module for +flavor+ (nil when unknown).
    # @api private
    def self.resolve_flavor(flavor)
      Pubid.eager_load_flavors!
      Pubid::Registry.get(FLAVOR_ALIASES.fetch(flavor, flavor))
    end

    # @api private
    def self.unknown_flavor_message(flavor)
      registered = Pubid::Registry.flavor_names.join(", ")
      "unknown flavor #{flavor.inspect} (registered: #{registered})"
    end

    # The parse report: the Rust CLI's `ParseReport` shape.
    #
    # @param input [String]
    # @param id [Pubid::Identifier]
    # @return [Hash]
    def self.report_for(input, id)
      hash = id.to_hash
      type = hash["_type"].to_s
      urn = identifier_urn(id)
      {
        "input" => input,
        "flavor" => type.split(":")[1].to_s,
        "type" => type,
        "hash" => hash,
        "human" => id.to_s,
        "urn" => urn,
        "urn_scheme" => urn_scheme(urn),
      }
    end

    # `id.to_urn` or nil when the flavor emits none for this identifier.
    # @api private
    def self.identifier_urn(id)
      id.to_urn
    rescue StandardError
      nil
    end

    # "mrn" for the `urn:mrn:` members, "urn" for the plain RFC 8141
    # forms, nil when there is no URN (mirrors the Rust `urn_scheme`).
    # @api private
    def self.urn_scheme(urn)
      return nil if urn.nil?

      urn.start_with?("urn:mrn:") ? "mrn" : "urn"
    end

    # The identifier is the first non-option argument; a multi-word
    # identifier passed as separate words is joined back with spaces.
    # @api private
    def self.identifier_argument(rest)
      return nil if rest.empty?

      rest.join(" ")
    end

    # Parse the option list of a single-identifier command.
    #
    # @return [Array(Hash, Array<String>, OptionParser, String)]
    #   options, positional arguments, parser, error message (nil when ok)
    # @api private
    def self.parse_args(args, command, flavor:)
      opts = { flavor: nil, json: false, help: false }
      parser = OptionParser.new do |o|
        flavor_opt = flavor ? " [--flavor FLAVOR]" : ""
        o.banner = "Usage: pubid #{command} <identifier>#{flavor_opt} [--json]"
        if flavor
          o.on("--flavor FLAVOR", "Parse through this flavor only") do |v|
            opts[:flavor] = v
          end
        end
        o.on("--json", "Emit machine-readable JSON") { opts[:json] = true }
        o.on("-h", "--help", "Show this help") { opts[:help] = true }
      end
      rest = parser.parse(args)
      [opts, rest, parser, nil]
    rescue OptionParser::ParseError => e
      [opts, [], parser, e.message]
    end

    # @api private
    def self.help(out, parser)
      out.puts(parser.to_s)
      EXIT_OK
    end

    # @api private
    def self.fail(err, message, code = EXIT_INVALID)
      err.puts(message)
      code
    end
  end
end
