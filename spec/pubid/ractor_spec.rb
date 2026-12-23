# frozen_string_literal: true

require "spec_helper"

# Ractor isolation under the two-tier Context architecture (issues #886,
# #899): GLOBAL READ-ONLY content (flavor registry, pubid URN schemas, the
# format registry, derived lookup tables, frozen DSL values) is published
# as shareable snapshots every Ractor reads; CONTEXT memos live per Ractor
# (Pubid::RactorSupport.store). So a non-main Ractor can normalize, look
# up and inspect identifiers without Ractor::IsolationError.
RSpec.describe "Ractor safety" do
  before do
    skip "Ractor is required" unless defined?(Ractor) && Ractor.respond_to?(:new)

    # Load what the worker examples reference on the main Ractor first:
    # these examples cover what a worker may read, not autoloading inside
    # a worker (Ruby < 3.4 cannot autoload there).
    Pubid::Iso.identifier_types
    Pubid::Adobe.identifier_types
    Pubid::Iala.identifier_types
    Pubid::PubidUrn.flavor_schema("iso")
    Pubid::Core::UpdateCodes
    Pubid::Parg::Artifact
    Pubid.eager_load_flavors!
  end

  def ractor_value(ractor)
    ractor.respond_to?(:value) ? ractor.value : ractor.take
  end

  # The full parse path also needs two dependency fixes, not yet in every
  # released dependency: lutaml's implicit-collection-default Ractor
  # metadata snapshot (lutaml/lutaml#1797) and parsanol's PARG preprocess
  # Ractor dispatch (parsanol/parsanol-ruby#691). The parse examples
  # activate as soon as the resolved dependencies carry them.
  def require_ractor_parse_dependencies
    unless Lutaml::Model::Attribute.method_defined?(:implicit_collection_default?)
      skip "requires lutaml with implicit collection default snapshots (lutaml#1797)"
    end
    Parsanol::PARG::Preprocess
    unless Parsanol::PARG::Preprocess.const_defined?(:BUILTIN)
      skip "requires parsanol with Ractor-safe PARG preprocess (parsanol-ruby#691)"
    end
  end

  # One canonical human identifier per registered flavor, each verified to
  # parse through its own flavor module. A flavor registered without a
  # sample fails the coverage assertion below, so adding a flavor means
  # adding its sample here. IALA's is the legacy A-session form on purpose:
  # it routes through the class-declared type letter alias.
  def flavor_samples
    {
      "3gpp" => "3GPP TS 36.101",
      "adobe" => "Adobe Technical Note #5004",
      "amca" => "AMCA 210-07",
      "ansi" => "ANSI C63.4-2003",
      "api" => "API BULL 5100",
      "arxiv" => "arXiv:2103.12345",
      "ashrae" => "ASHRAE 90.1-2019",
      "asme" => "ASME B1.1-2003",
      "astm" => "ASTM B117-19",
      "bipm" => "SI MEP A1",
      "bsh" => "BSH 1",
      "bsi" => "BS 8536-2:2016",
      "bsi_pfs" => "BS 8536-2:2016",
      "calconnect" => "CC 11001:2024",
      "calconnect_pfs" => "CC 11001:2024",
      "ccsds" => "CCSDS 100.0-G-1",
      "cen" => "EN 1234:2019",
      "cen_cenelec" => "EN 1234:2019",
      "cen_pfs" => "EN 1234:2019",
      "cie" => "CIE 15:2018",
      "csa" => "CSA A451.1-M86",
      "doi" => "10.1000/xyz123",
      "doi_pfs" => "10.1000/xyz123",
      "easc" => "ПМГ 126-2013",
      "ecma" => "ECMA-262",
      "etsi" => "ETSI EN 300 328 V2.1.1",
      "etsi_pfs" => "ETSI EN 300 328 V2.1.1",
      "eu" => "Regulation (EU) 2019/1234",
      "evs" => "EVS-EN 1234:2019",
      "gb" => "GB/T 1234-2019",
      "gost" => "GOST 1234-56",
      "iala" => "IALA A12-01",
      "iana" => "IANA iec.60050",
      "idf" => "IDF 123",
      "iec" => "IEC 61010-1:2010",
      "ieee" => "IEEE Std 802.3-2018",
      "ietf" => "RFC 1234",
      "iho" => "IHO S-100 5.0.0",
      "isbn" => "978-1-56619-909-4",
      "iso" => "ISO 9001:2015",
      "itu" => "ITU-T G.711",
      "jcgm" => "JCGM 200:2012",
      "jis" => "JIS B 0001",
      "nema" => "NEMA 250",
      "niso" => "NISO RP-7-2012",
      "nist" => "NIST SP 800-53",
      "oasis" => "OASIS amqp-core-v1.0",
      "ogc" => "OGC 06-121r9",
      "oiml" => "OIML R 76-1:2006",
      "omg" => "OMG formal/2019-02-04",
      "plateau" => "PLATEAU Handbook #00 第5.0版",
      "sae" => "SAE J1739",
      "un" => "A/RES/72/1",
      "w3c" => "W3C REC-webgl-20110317",
      "wmo" => "WMO/TD-No. 1500",
      "xsf" => "XEP 0001",
    }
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

  # GLOBAL READ-ONLY tier: a derived table is published once from the main
  # Ractor and every worker reads the same shareable snapshot (#899).

  it "reads a flavor's pubid URN schema from the snapshot in a non-main Ractor" do
    result = ractor_value(Ractor.new do
      [Pubid::PubidUrn.flavor_schema("iso").equal?(Pubid::Iso::PubidUrnSchema),
       Pubid::PubidUrn.type_schema!("pubid:iso:international-standard",
                                    error: Pubid::Errors::UrnParseError).class.name]
    end)

    expect(result).to eq([true, "Pubid::PubidUrn::TypeSchema"])
  end

  it "reads the IEEE compaction table from the published snapshot in a non-main Ractor" do
    expected = Pubid::Ieee::Compaction.sub_hash_for("Std")

    result = ractor_value(Ractor.new do
      Pubid::Ieee::Compaction.sub_hash_for("Std")
    end)

    expect(result).to eq(expected)
  end

  it "builds the IEEE compaction table in its own context when no snapshot is published" do
    # A worker that arrives before the main Ractor ever compacted: drop the
    # published snapshot so the worker has to build its Ractor-local copy.
    compaction = Pubid::Ieee::Compaction
    if compaction.instance_variable_defined?(:@sub_hash_snapshot)
      compaction.remove_instance_variable(:@sub_hash_snapshot)
    end
    expected = compaction.build_sub_hash_map["Std"]

    result = ractor_value(Ractor.new do
      Pubid::Ieee::Compaction.sub_hash_for("Std")
    end)

    expect(result).to eq(expected)
  end

  # CONTEXT tier: the per-flavor class-level memos (#899) are per-Ractor
  # bags, so a worker resolves them without writing the module.

  it "resolves a flavor's identifier types and short lookup in a non-main Ractor" do
    result = ractor_value(Ractor.new do
      [Pubid::Adobe.identifier_types.size,
       Pubid::Adobe.identifier_klass_for_short("ATN").to_s]
    end)

    expect(result).to eq([Pubid::Adobe.identifier_types.size,
                          "Pubid::Adobe::Identifiers::TechNote"])
  end

  it "routes a class-declared type letter alias in a non-main Ractor" do
    result = ractor_value(Ractor.new do
      [Pubid::Iala::Identifiers::GeneralAssembly.type_letter_aliases,
       Pubid::Iala.identifier_klass_for_type_letter("A").to_s]
    end)

    expect(result).to eq([["A"], "Pubid::Iala::Identifiers::GeneralAssembly"])
  end

  # Full parse path, dependency-gated (see require_ractor_parse_dependencies).

  it "parses an ISO identifier in a non-main Ractor" do
    require_ractor_parse_dependencies

    result = ractor_value(Ractor.new { Pubid::Iso.parse("ISO 123").to_s })

    expect(result).to eq("ISO 123")
  end

  it "has a Ractor sample for every registered flavor" do
    missing = Pubid::Registry.flavor_names - flavor_samples.keys

    expect(missing).to be_empty
  end

  it "parses every registered flavor in a non-main Ractor" do
    require_ractor_parse_dependencies

    results = ractor_value(Ractor.new(flavor_samples) do |samples|
      samples.to_h do |name, sample|
        parsed = Pubid::Registry.get(name).parse(sample)
        [name,
         parsed.is_a?(Pubid::Identifier) ? parsed.to_s : parsed.class.name]
      end
    end)

    expect(results.values).to all(be_a(String))
    expect(results["iala"]).to eq("IALA A12-01")
  end
end
