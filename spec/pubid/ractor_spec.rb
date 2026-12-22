# frozen_string_literal: true

require "spec_helper"

# Ractor isolation (issue #886): the gem's lazy class-level memos live in
# per-Ractor storage, its shared constants are shareable, and read-only
# state (registry, format registry) is snapshotted — so a non-main Ractor
# can normalize and inspect identifiers without Ractor::IsolationError.
RSpec.describe "Ractor safety" do
  before do
    skip "Ractor is required" unless defined?(Ractor) && Ractor.respond_to?(:new)

    # Load what the worker examples reference on the main Ractor first:
    # these examples cover what a worker may read, not autoloading inside
    # a worker (Ruby < 3.4 cannot autoload there).
    Pubid::Iso.identifier_types
    Pubid::Core::UpdateCodes
    Pubid::Parg::Artifact
  end

  def ractor_value(ractor)
    ractor.respond_to?(:value) ? ractor.value : ractor.take
  end

  it "applies UpdateCodes in a non-main Ractor" do
    result = ractor_value(Ractor.new do
      Pubid::Core::UpdateCodes.apply("ISO 123", :iso)
    end)

    expect(result).to eq("ISO 123")
  end

  it "lists the UpdateCodes flavors in a non-main Ractor" do
    flavors = ractor_value(Ractor.new do
      Pubid::Core::UpdateCodes.flavors.map(&:to_s)
    end)

    expect(flavors).to include("iso")
  end

  it "loads UpdateCodes YAML for a flavor in a non-main Ractor" do
    result = ractor_value(Ractor.new do
      Pubid::Core::UpdateCodes.for_flavor(:iso).is_a?(Hash)
    end)

    expect(result).to be(true)
  end

  it "reads the flavor registry and typed stages in a non-main Ractor" do
    result = ractor_value(Ractor.new do
      [Pubid::Iso.identifier_types.include?(Pubid::Iso::Identifiers::InternationalStandard),
       Pubid::Iso.all_typed_stages.any? { |t| t.code.to_s == "is" },
       Pubid::Registry.flavors.key?("iso")]
    end)

    expect(result).to eq([true, true, true])
  end

  it "resolves the format registry in a non-main Ractor" do
    renderer = ractor_value(Ractor.new do
      Pubid::Iso::Identifier.format_registry.renderer_for(:human).name
    end)

    expect(renderer).to eq("Pubid::Renderers::HumanReadable")
  end

  it "loads the PARG artifact for a flavor in a non-main Ractor" do
    checksum = ractor_value(Ractor.new do
      Pubid::Parg::Artifact.for(:iso).checksum
    end)

    expect(checksum).to be_a(String)
  end

  # The full parse path also needs two dependency fixes, not yet in every
  # released dependency: lutaml's implicit-collection-default Ractor
  # metadata snapshot (lutaml/lutaml#1797) and parsanol's PARG preprocess
  # Ractor dispatch (parsanol/parsanol-ruby#691). The example activates as
  # soon as the resolved dependencies carry them.
  it "parses an ISO identifier in a non-main Ractor" do
    unless Lutaml::Model::Attribute.method_defined?(:implicit_collection_default?)
      skip "requires lutaml with implicit collection default snapshots (lutaml#1797)"
    end
    Parsanol::PARG::Preprocess
    unless Parsanol::PARG::Preprocess.const_defined?(:BUILTIN)
      skip "requires parsanol with Ractor-safe PARG preprocess (parsanol-ruby#691)"
    end

    result = ractor_value(Ractor.new { Pubid::Iso.parse("ISO 123").to_s })

    expect(result).to eq("ISO 123")
  end
end
