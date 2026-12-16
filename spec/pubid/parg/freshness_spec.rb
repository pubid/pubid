# frozen_string_literal: true

require "digest"
require "json"
require "parsanol"

# TODO.SOTA/04: the artifacts are the parser of record, so each one must
# carry the freshness envelope parsanol#210 introduced (source_hash +
# compiler_version) and its embedded .parg source must hash to that
# source_hash. An artifact baked before the envelope existed, or one whose
# source was hand-edited afterwards, fails here instead of parsing
# silently in production.
RSpec.describe "PARG artifact freshness" do
  paths = Dir[File.join(Pubid::Parg::Artifact::DATA_DIR, "*.json")].sort

  it "ships artifacts for the grammar-backed flavors" do
    expect(paths).not_to be_empty
  end

  it "carries the freshness envelope and matches the embedded source" do
    failures = paths.filter_map do |path|
      artifact = Parsanol::PARG::Artifact.load(path)
      flavor = File.basename(path, ".json")

      if artifact.source_hash.nil? || artifact.compiler_version.nil?
        "#{flavor}: missing source_hash/compiler_version"
      elsif !artifact.fresh_against?(artifact.envelope["source"])
        "#{flavor}: embedded source does not hash to source_hash"
      end
    end

    expect(failures).to eq([])
  end

  # The vendored `data/parg/<name>.parg` sidecars are the embedded source's
  # provenance copy: the Ruby runtime recompiles a `use <name>`-importing
  # artifact and merges the import from the sidecar beside it, so the
  # sidecar must be the exact source that artifact was baked from (its
  # source_hash). A stale sidecar parses with a different grammar.
  it "ships every .parg sidecar matching its artifact's source_hash" do
    sidecars = Dir[File.join(Pubid::Parg::Artifact::DATA_DIR, "*.parg")].sort
    failures = sidecars.filter_map do |path|
      name = File.basename(path, ".parg")
      artifact_path = File.join(Pubid::Parg::Artifact::DATA_DIR, "#{name}.json")
      next unless File.exist?(artifact_path)

      want = JSON.parse(File.read(artifact_path))["source_hash"]
      # The source_hash is over the LF source text; a Windows checkout may
      # have converted the sidecar to CRLF (core.autocrlf), so normalize.
      got = Digest::SHA256.hexdigest(File.binread(path).gsub("\r\n", "\n"))
      "#{name}.parg does not match #{name}.json source_hash" if want && got != want
    end

    expect(failures).to eq([])
  end
end
