# frozen_string_literal: true

# RubyGems' `gem push` creates the gem attestation through sigstore 0.3.0 ->
# protobug 0.2.0, whose JSON decoder calls
#
#   JSON.parse(json, allow_blank: false, create_additions: false,
#              allow_nan: false, allow_infinity: false)
#
# Ruby 4.1's json gem rejects those keywords (ArgumentError: unknown
# keywords), so the attestation fails and the gem pushes unsigned
# (pubid#892). Route those calls to Yeptris::JSON.load — the project's
# JSON engine — instead of the stdlib json parser.
#
# Loaded through RUBYOPT for the push step only (see release.yml). The
# gem/sigstore-cli process does not see the project's bundle on its load
# path, so the bundle's yeptris (and its ffi dependency) are added first.
# Should yeptris still be unavailable, the legacy keywords are dropped and
# the stdlib parser is used, so a release never fails on this shim.

begin
  require "yeptris"
rescue LoadError
  root = File.expand_path("..", __dir__)
  pattern = File.join(root, "vendor/bundle/ruby/*/gems/{yeptris,ffi}-*/lib")
  Dir[pattern].each do |lib|
    $LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
  end
  begin
    require "yeptris"
  rescue LoadError => e
    warn "release_json_compat: yeptris is unavailable (#{e.message}); the " \
         "legacy JSON.parse keywords are dropped and the stdlib parser is used"
  end
end

require "json"

module Pubid
  # The Ruby 4.1 JSON.parse keyword compatibility for the release job.
  module ReleaseJsonCompat
    # The keywords protobug passes that Ruby 4.1's json no longer accepts.
    LEGACY_KEYWORDS = %i[
      allow_blank create_additions allow_nan allow_infinity
    ].freeze

    def parse(source, *args, **kwargs)
      legacy = kwargs.each_key.any? { |key| LEGACY_KEYWORDS.include?(key) }
      return super unless legacy
      return ::Yeptris::JSON.load(source) if defined?(::Yeptris::JSON)

      super(source)
    end
  end
end

JSON.singleton_class.prepend(Pubid::ReleaseJsonCompat)
