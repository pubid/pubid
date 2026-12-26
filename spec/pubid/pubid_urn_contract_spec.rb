# frozen_string_literal: true

require "spec_helper"

# The pubid-scheme URN contract (issue #656), for every registered flavor.
#
# The pubid-scheme URN is the slug source for relaton (relaton/relaton#441),
# so over the whole pass-fixture corpus of a flavor it must:
#   (a) emit, for every identifier;
#   (b) round-trip: Pubid.parse_urn(id.to_pubid_urn).to_hash == id.to_hash;
#   (c) be injective: two different hashes never share a URN;
#   (d) be path-safe: only [A-Za-z0-9._~,()-] and ":", no empty segment.
#   (e) keep its facets spelling only: with every `f` group cut, the URN
#       parses to an id that is ==, hash-equal and === to the original.
#
# The official URN (#to_urn) is NOT under this contract: it may be lossy.
#
# The table is complete (issue #670): every flavor carries a schema and
# passes, so PENDING is empty. A flavor added tomorrow lands with its
# schema, its docs/URN-SCHEMES.adoc section and its corpus row in the same
# change; until then its example runs as `pending` (list it here), and the
# red "expected pending to fail" is the signal to delete the entry.
module PubidUrnContract
  extend FixtureFileHelper

  FIXTURE_ROOT = File.expand_path("../fixtures", __dir__)
  DESIGN_DOC = File.expand_path("../../docs/URN-SCHEMES.adoc", __dir__)
  PATH_SAFE = /\Aurn:pubid:[A-Za-z0-9._~,()\-:]+\z/

  # flavor registry name => fixture directory, where the two differ.
  FIXTURE_DIRS = { "3gpp" => "tgpp", "asd-stan" => "asd_stan" }.freeze

  # Flavors with no fixture corpus (adobe and sae have no pass/ files):
  # the literals stand in for one, so the contract exercises their schema
  # all the same.
  LITERALS = {
    # The PFS-compiled dev alias of doi has no fixture corpus; the same
    # doi literals stand in for one (its parity spec carries the full
    # inventory).
    "doi_pfs" => ["doi:10.1000/182", "10.1006/jmbi.1998.2354",
                  "DOI:10.6028/NIST.2022-04-15.001",
                  "https://doi.org/10.1000/182"],
    # The PFS-compiled dev alias of etsi has no fixture corpus; these
    # corpus literals stand in for one (its parity spec carries the full
    # 24,718-row inventory).
    "etsi_pfs" => ["ETSI EG 200 053 V1.5.1 (2004-06)",
                   "ETSI GTS GSM 02.01 V5.5.0 (1999-08)",
                   "ETSI GR NFV-EVE 008 V3.1.1 (2017-12)",
                   "ETSI EN 300 175"],
    # The PFS-compiled dev aliases have no fixture corpus; the faces the
    # parity harnesses carry stand in for one.
    "calconnect_pfs" => ["CC 18011", "CC 18011:2018", "CC/DIR 10006:2019",
                         "CC/Adv 0707.1:2007", "CC/A 0812-1:2008",
                         "CC/WD 51017:2024-07-23"],
    "cen_pfs" => ["EN 1325", "EN 10160:1999", "EN 12464-1:2011",
                  "EN 1177:2018"],
    # The PFS-compiled module-composition alias of bsi has no fixture
    # corpus; the absorbed faces (plus the composed consolidated and the
    # PAS designation) stand in for one — the full 1,500-row ledger lives
    # in spec/pubid/bsi_pfs/parity_spec.rb.
    "bsi_pfs" => ["BS 10005:1995", "BS 1016-107.2:1991", "BS 1000A:1961",
                  "BS 5550-1.3.3:1980", "PAS 003:1994", "PD 5730",
                  "BS 10125:2014+A1:2016"],
    "adobe" => ["Adobe TN 5014", "Adobe Technical Note 5902", "adobe-glyph-list",
                "adobe-japan1-7", "adobe-postscript-3"],
    "sae" => ["SAE J3016_202104", "SAE J3016", "SAE AS6108A", "SAE ARP5548",
              "SAE AMS2750F"],
  }.freeze

  PENDING = [].freeze

  module_function

  # One flavor name for each module: "cen" is an alias of "cen_cenelec".
  def flavors
    Pubid.eager_load_flavors!
    Pubid::Registry.flavor_names.sort
      .group_by { |name| Pubid::Registry.get(name) }
      .values.map { |names| names.max_by(&:length) }
  end

  def inputs(flavor)
    return LITERALS.fetch(flavor) if LITERALS.key?(flavor) &&
                                     Dir.glob(File.join(FIXTURE_ROOT, flavor,
                                                        "**", "pass", "*.txt")).empty?

    dir = File.join(FIXTURE_ROOT, FIXTURE_DIRS.fetch(flavor, flavor))
    Dir.glob(File.join(dir, "**", "pass", "*.txt")).flat_map do |file|
      read_pass_fixture_entries(file).map(&:first)
    end.uniq
  end

  def path_safe?(urn)
    PATH_SAFE.match?(urn) && !urn.include?("::") && !urn.end_with?(":")
  end

  # @return [Array<String>] the failures over the corpus of +flavor+
  def failures(flavor)
    mod = Pubid::Registry.get(flavor)
    seen = {}
    inputs(flavor).each_with_object([]) do |input, failures|
      failure = check(mod, input, seen)
      failures << failure if failure
      # A pending flavor fails on its first id; the rest is no news.
      break failures if failure && PENDING.include?(flavor)
    end
  end

  # A fixture that does not parse is the fixture spec's concern, not this
  # contract's. Two classes mean "does not parse": the contract's own
  # ParseError, and the engine's BindError, which some grammars still leak
  # (recorded in docs/URN-SCHEMES.adoc). Any other error from parse — a
  # builder crash — is NOT skipped: it is reported as a failure here.
  # Resolved when the rescue runs: the engine loads with the first parse.
  def parse_failures
    [Pubid::Errors::ParseError,
     (::Parsanol::PARG::BindError if defined?(::Parsanol::PARG::BindError))]
      .compact
  end

  def parsed(mod, input)
    mod.parse(input)
  rescue *parse_failures
    nil
  end

  def check(mod, input, seen)
    id = parsed(mod, input) or return
    hash = id.to_hash
    urn = id.to_pubid_urn
    return "#{input}: not path-safe: #{urn}" unless path_safe?(urn)

    back = Pubid.parse_urn(urn).to_hash
    return "#{input}: #{urn} -> #{back.inspect}" unless back == hash
    return "#{input}: collision on #{urn}" if seen.fetch(urn, hash) != hash

    seen[urn] = hash
    nil
  rescue StandardError => e
    "#{input}: #{e.class}: #{e.message[0, 120]}"
  end

  # The facets are spelling only (issue #656): an id whose facets are cut
  # must still be ==, have the same hash, and match with === in both
  # directions. So a value can be a facet only if those all skip it.
  # @return [Array<String>] the failures over the corpus of +flavor+
  def facet_failures(flavor)
    mod = Pubid::Registry.get(flavor)
    inputs(flavor).filter_map { |input| facet_check(mod, input) }
  end

  def facet_check(mod, input)
    id = parsed(mod, input) or return
    urn = id.to_pubid_urn
    cut = cut_facets(urn)
    return if cut == urn

    # Against the id of the FULL URN, not the parsed one: a field that
    # `from_hash` does not restore (ISO's typed_stage.original_abbr) is the
    # round-trip spec's concern, and would hide what the cut does.
    full = Pubid.parse_urn(urn)
    back = build_cut(cut)
    broken = { "==" => back == full && full == back,
               "hash" => back.hash == full.hash,
               "===" => (full === back) && (back === full),
               "canonical" => cut_facets(back.to_pubid_urn) == cut }
      .reject { |_, ok| ok }
    "#{input}: #{urn}: #{broken.keys.join(', ')}" unless broken.empty?
  rescue StandardError => e
    "#{input}: cut #{cut}: #{e.class}: #{e.message[0, 120]}"
  end

  # The id of a cut URN, without the canonical gate of Pubid.parse_urn. A
  # facet that is written from another value (NIST's "translation" is
  # "(<code>)" of the lang atom) comes back on re-encoding, so the cut URN
  # itself is not canonical; the "canonical" check above still requires
  # that the canonical form differ from the cut only in facets.
  def build_cut(cut)
    body = cut.delete_prefix(Pubid::PubidUrn::PREFIX)
    Pubid.from_hash(Pubid::PubidUrn::Decoder.new(body).to_identifier_hash)
  end

  # +urn+ without any facet group, nested identifiers included.
  def cut_facets(urn)
    "#{Pubid::PubidUrn::PREFIX}#{cut_body(urn.delete_prefix(Pubid::PubidUrn::PREFIX))}"
  end

  def cut_body(body)
    flavor, rest = body.split(":", 2)
    tokens = Pubid::PubidUrn.split_top(rest, ":")
    tokens = tokens.take_while { |token| token != "f" }
    "#{flavor}:#{tokens.map { |token| cut_nested(token) }.join(':')}"
  end

  # Cut the facets inside every bracketed identifier of a segment.
  def cut_nested(segment)
    out = +""
    depth = 0
    start = nil
    segment.each_char.with_index do |char, index|
      if char == "("
        start = index if depth.zero?
        depth += 1
      elsif char == ")"
        depth -= 1
        out << "(#{cut_group(segment[(start + 1)...index])})" if depth.zero?
      elsif depth.zero?
        out << char
      end
    end
    out
  end

  # The inner of a bracketed group: a comma-joined list of node bodies.
  # The edges atom (the document graph, issue #806) wraps its target list
  # one level deeper than the other nested atoms — "((iso:is:9001))" — so
  # each element is unwrapped, its own groups cut, then its node body cut,
  # before it is wrapped back. Anything not fully bracketed is a plain
  # node body and takes the cut_body path the other atoms always had.
  def cut_group(inner)
    items = Pubid::PubidUrn.split_top(inner, ",")
    if items.all? { |item| item.start_with?("(") && item.end_with?(")") }
      items.map do |item|
        "(#{cut_body(cut_nested(item[1..-2]))})"
      end.join(",")
    else
      cut_body(inner)
    end
  end
end

RSpec.describe "pubid-scheme URN contract" do
  # The per-flavor split (owner ruling 2026-11-25): each flavor's URN
  # documentation lives in lib/pubid/<module dir>/urn.adoc under its
  # [[urn-<flavor>]] anchor; docs/URN-SCHEMES.adoc is the index. Two
  # module dirs differ from their registry keys (a Ruby constant cannot
  # lead with a digit; the cen alias collapses onto cen_cenelec).
  URN_DOC_DIRS = { "3gpp" => "tgpp", "cen" => "cen_cenelec",
                   "asd-stan" => "asd_stan" }.freeze

  it "has a pubid-scheme section in its own URN doc for every flavor" do
    missing = PubidUrnContract.flavors.reject do |flavor|
      path = File.expand_path(
        "../../lib/pubid/#{URN_DOC_DIRS.fetch(flavor, flavor)}/urn.adoc",
        __dir__,
      )
      File.exist?(path) && File.read(path).include?("[[urn-#{flavor}]]")
    end
    expect(missing).to be_empty
  end

  it "lists no unknown flavor as pending" do
    expect(PubidUrnContract::PENDING - PubidUrnContract.flavors).to be_empty
  end

  PubidUrnContract.flavors.each do |flavor|
    describe flavor do
      before do
        if PubidUrnContract::PENDING.include?(flavor)
          pending("pubid-scheme schema not landed")
        end
      end

      it "emits, round-trips, is injective and path-safe over the corpus" do
        expect(PubidUrnContract.inputs(flavor)).not_to be_empty

        failures = PubidUrnContract.failures(flavor)
        expect(failures).to be_empty,
                            "#{failures.size} failures:\n" \
                            "#{failures.first(20).join("\n")}"
      end

      it "keeps an id with its facets cut ==, hash-equal and === to the original" do
        failures = PubidUrnContract.facet_failures(flavor)
        expect(failures).to be_empty,
                            "#{failures.size} failures:\n" \
                            "#{failures.first(20).join("\n")}"
      end
    end
  end
end
