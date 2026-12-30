# frozen_string_literal: true

require "yaml"
require "pathname"

module Pubid
  module Core
    # Centralized update_codes loader and applier.
    #
    # Reads YAML files from data/{flavor}/update_codes.yaml and applies
    # substitution patterns to normalize malformed identifiers BEFORE parsing.
    #
    # Each flavor's parse entry point calls UpdateCodes.apply(code, :flavor)
    # before any parser-specific preprocessing.
    #
    # Format in YAML files:
    #   plain string match: "IEC 60285-/1:1989"  →  "IEC 60285-1:1989"
    #   regex match:        "/^NBS CIRC sup$/"   →  "NBS CIRC 24e7sup"
    #   regex with flags:   "/^nbs\\b/i"          →  "NBS"
    #
    # Plain strings use full-line anchoring (^pattern$).
    # Regex patterns are wrapped in /.../ slashes with optional trailing flags
    # (i = IGNORECASE, m = MULTILINE, x = EXTENDED) and applied via gsub.
    class UpdateCodes
      # Ractor boundary: a constant read from a non-main Ractor must be
      # shareable — the Pathname is deep-frozen (its path string included)
      # so every Ractor can read it.
      DATA_DIR = Ractor.make_shareable(
        Pathname.new(__dir__).join("../../../data").expand_path
      )

      # Regex literal: /body/flags  where flags is optional (i, m, x).
      REGEX_LITERAL = %r{\A/(.*)/([imx]*)\z}m

      class << self
        # Apply update_codes substitutions for the given flavor.
        #
        # @param code [String] identifier string to normalize
        # @param flavor [Symbol, String] flavor name
        #   (e.g., :iso, :iec, :ieee, :nist)
        # @return [String] normalized identifier string
        #
        # @example
        #   UpdateCodes.apply("IEC 60285-/1:1989", :iec)
        #   # => "IEC 60285-1:1989"
        def apply(code, flavor)
          plan = apply_plan_for_flavor(flavor)
          ops = plan[:ops]
          return code if ops.empty?

          # `^`/`$` are line anchors: an input carrying a newline (or a plan
          # whose substitutions can introduce one) takes the sequential gsub
          # route. No update_codes file currently has either, so the fast
          # route below is the one the parse path runs.
          if code.include?("\n") || plan[:multiline]
            return sequential_apply(code, compiled_for_flavor(flavor))
          end

          owned = false
          ops.each do |kind, a, b|
            if kind == :exact
              # A run of plain-string rules collapses to one content-keyed
              # lookup: every rule is `/^literal$/` → replacement, so on a
              # single-line input the run is a pure function of the whole
              # string. `nil` cannot be a map value (replacements are
              # strings), so `nil` means "no rule in the run matched".
              mapped = a[code]
              if mapped
                code = mapped.dup
                owned = true
              end
            elsif a.match?(code)
              # Only rewrite a buffer this call already owns; an untouched
              # receiver stays the same object (no copy for a non-matching
              # regex rule).
              if owned
                code.gsub!(a, b)
              else
                code = code.gsub(a, b)
                owned = true
              end
            end
          end
          code
        end

        # The flavor's substitutions as [Regexp, replacement] pairs,
        # compiled once per Ractor: the parse path applies them on every
        # call, so rebuilding the Regexp per entry per call dominated the
        # pre-parse cost.
        #
        # @param flavor [Symbol, String] flavor name
        # @return [Array<Regexp, String>] the compiled substitution list
        def compiled_for_flavor(flavor)
          cache = (Ractor.current[COMPILED_SLOT] ||= {})
          flavor_key = flavor.to_s.to_sym
          cache[flavor_key] ||= (for_flavor(flavor_key) || {}).map do |from, to|
            [compile_pattern(from), to.to_s]
          end
        end

        # The parse-time plan behind {apply}: the compiled rules in file
        # order, with every run of consecutive plain-string rules folded into
        # one content-keyed lookup. A plain rule compiles to `/^escaped$/`,
        # so on a single-line input a whole run is a pure function of the
        # string; precomputing that function turns up to ~170 gsub calls per
        # identifier (IEEE, IEC, NIST carry that many plain rules) into one
        # Hash lookup that allocates nothing when no rule matches. Regex
        # rules stay sequential gsubs in their file position.
        #
        # @param flavor [Symbol, String] flavor name
        # @return [Hash] `{ ops: Array, multiline: Boolean }`; an op is
        #   `[:exact, {String => String}]` or `[:regex, Regexp, String]`
        def apply_plan_for_flavor(flavor)
          cache = (Ractor.current[PLAN_SLOT] ||= {})
          flavor_key = flavor.to_s.to_sym
          cache[flavor_key] ||= build_apply_plan(for_flavor(flavor_key))
        end

        # The lazy caches live in the CURRENT Ractor's local storage
        # (Ractor.current[...]): a class-level instance-variable write from a
        # non-main Ractor raises Ractor::IsolationError, and a class-level
        # Hash populated on the main Ractor is not shareable anyway. Every
        # Ractor — the main one included — memoizes its own copy.
        CACHE_SLOT = :pubid_update_codes_cache
        FLAVORS_SLOT = :pubid_update_codes_flavors
        COMPILED_SLOT = :pubid_update_codes_compiled
        PLAN_SLOT = :pubid_update_codes_plan

        # Get the loaded update_codes hash for a flavor (cached per Ractor).
        #
        # @param flavor [Symbol, String] flavor name
        # @return [Hash, nil] the YAML hash, or nil if file doesn't exist
        def for_flavor(flavor)
          cache = (Ractor.current[CACHE_SLOT] ||= {})
          flavor_key = flavor.to_s.to_sym
          cache[flavor_key] ||= load_yaml(flavor_key)
        end

        # Available flavors that have update_codes files (cached per Ractor).
        #
        # @return [Array<Symbol>] flavors with data/{flavor}/update_codes.yaml
        def flavors
          Ractor.current[FLAVORS_SLOT] ||= DATA_DIR.children.select(&:directory?).map do |dir|
            dir.basename.to_s.to_sym
          end.select { |f| (DATA_DIR / f.to_s / "update_codes.yaml").exist? }
        end

        # Compile a YAML key into a Regexp. Plain strings are anchored to the
        # full line; regex literals support optional trailing flags.
        def compile_pattern(from)
          match = from.to_s.match(REGEX_LITERAL)
          return /^#{Regexp.escape(from.to_s)}$/ unless match

          Regexp.new(match[1], compile_options(match[2]))
        end

        def compile_options(flags)
          options = 0
          options |= Regexp::IGNORECASE if flags.include?("i")
          options |= Regexp::MULTILINE if flags.include?("m")
          options |= Regexp::EXTENDED if flags.include?("x")
          options
        end

        private

        # Fold a flavor's rules (in file order) into the {apply} plan.
        # Consecutive plain-string rules become one resolve map: for each
        # initial key, simulate the run's sequential substitutions once so
        # the whole run is a single lookup (`X` not in the map stays `X`).
        def build_apply_plan(rules)
          return { ops: [], multiline: false }.freeze if rules.nil? ||
            rules.empty?

          multiline = false
          ops = []
          run = {}
          flush = lambda do
            next if run.empty?

            resolve = {}
            run.each_key do |initial|
              state = initial
              run.each { |from, to| state = to if state == from }
              resolve[initial] = state
            end
            ops << [:exact, resolve.freeze].freeze
            run.clear
          end

          rules.each do |from, to|
            source = from.to_s
            replacement = to.to_s
            literal = !REGEX_LITERAL.match?(source)
            # A newline anywhere (input or key/replacement) keeps the
            # sequential gsub route (`^`/`$` are line anchors), and so does
            # a backslash in a PLAIN rule's replacement: gsub would expand a
            # `\1`-style reference there, where the exact map stores the
            # replacement verbatim. A regex rule's own `\1` backreferences
            # are applied by its gsub either way. No shipped update_codes
            # file has either today.
            multiline ||= source.include?("\n") || replacement.include?("\n") ||
              (literal && replacement.include?("\\"))
            if literal
              run[source] = replacement
            else
              flush.call
              ops << [:regex, compile_pattern(source), replacement].freeze
            end
          end
          flush.call
          { ops: ops.freeze, multiline: multiline }.freeze
        end

        # The sequential route: apply every compiled rule in file order with
        # gsub (the line-anchor semantics `apply` relies on for multiline
        # input, and the behaviour before the exact-run plan existed).
        def sequential_apply(code, compiled)
          compiled.each do |pattern, replacement|
            code = code.gsub(pattern, replacement)
          end
          code
        end

        def load_yaml(flavor)
          yaml_path = DATA_DIR / flavor.to_s / "update_codes.yaml"
          return nil unless yaml_path.exist?

          YAML.load_file(yaml_path)
        end
      end
    end
  end
end
