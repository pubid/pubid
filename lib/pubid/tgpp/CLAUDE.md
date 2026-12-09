# 3GPP flavor notes

3GPP (`Pubid::Tgpp`) module naming and partial references.

These notes were part of the root `CLAUDE.md`. Read them before you change `lib/pubid/tgpp/` or `spec/pubid/tgpp/`. The root file keeps the cross-flavor contract that every flavor obeys.

- **Digit-leading flavor names (`3gpp`/`Pubid::Tgpp`)**: a relaton flavor whose name starts with a digit can't be a Ruby constant, so the module is spelled out (`Pubid::Tgpp`, files under `lib/pubid/tgpp/`) while the **external contract stays the digit form** everywhere it's observed: the registry key (`Pubid::Registry.register(:"3gpp", …)`), the polymorphic `_type` (`pubid:3gpp:…`), and the URN namespace (`urn:3gpp:…`). Three overrides bridge the gap — (1) `Identifier.polymorphic_name` post-processes the auto-derived name (`super&.sub(/\Apubid:tgpp:/, "pubid:3gpp:")`) so `_type`/`TGPP_TYPE_MAP` agree; (2) `UrnParser#flavor_name` returns `"3gpp"` so `strip_namespace` accepts `urn:3gpp:`; (3) the export layer registers `:tgpp` (NOT `:"3gpp"`) in `Export::Exporter::FLAVORS` because `FlavorExporter` maps the symbol via `Pubid.const_get(camelize(sym))`, and it reads fixtures from `spec/fixtures/tgpp/` — so this flavor's on-disk paths (`spec/pubid/tgpp/`, `spec/fixtures/tgpp/`) follow the module, not the digit name. `PREFIXES = ["3GPP"]` (the printed docidentifier is `3GPP TS …`; the parser also accepts the bare index form). Any future digit-leading flavor mirrors this split.

- **3GPP partial references — both trailing qualifiers are optional**: a 3GPP identifier is `[3GPP ]<TR|TS> <NN.NNN>[suffix][-part…][:<release>][/<version>]`. The release segment was already `.maybe` (a handful of legacy records omit it, e.g. `TS 29.215/2.0.0`) but the **version was mandatory**, so the bare reference a person actually types — `3GPP TS 23.207` — failed to parse. Every one of the 88,464 published `relaton-data-3gpp` index rows carries both, so the corpus never exercised the gap; it blocks the *consumer*, which must parse a user query to search that index. The fix is the ETSI three-step pattern verbatim — parser `(str("/") >> version).maybe`, builder `data[:version]&.to_s` (never `""`, so the no-defaults `to_hash` drops it), renderer appending each qualifier only when present — plus the URN pair. `type` and `number_core` stay required, and `version` still demands three dotted digit groups, so `TS`, `TS foo`, `TS 23.207/4.0`, `TS 23.207/` and `TS 23.207:` are all still rejected. **URN decision: only TRAILING empty segments are dropped, never interior ones.** A bare reference gets the clean `urn:3gpp:ts:23.207` instead of a malformed `urn:3gpp:ts:23.207::`, while the pre-existing release-less form keeps the URN it has always published (`TS 29.215/2.0.0` → `urn:3gpp:ts:29.215::2.0.0`, an interior empty segment `UrnParser` already reads back). Generator and parser are exact inverses for all four present/absent combinations. **One guard the optionality forced**: the `release` rule is deliberately generic (`match["^/:"].repeat(1)`), so once the version became optional a mistyped separator — `TS 23.207:2.0.0` — silently parsed with the *version* misfiled as the release, where it was structurally impossible before. `release` now carries a `(version_core >> any.absent?).absent?` lookahead, rejecting a trailing segment shaped exactly like a version. It is anchored at **end of input**, so a real release still wins whenever a version follows (`TS 23.207:Release 2000/9.0.0`); the empirical warrant is that **none** of the 27 distinct releases in the 88,464 published rows contains a dot at all. **Landmine in the trailing-strip loop**: a bare `Array#any?` tests element *truthiness*, so `[nil, nil].any?` is `false` and strips nothing — the loop guard must be `until segments.empty? || !blank?(segments.last)`. **Nothing about the stored shape changed**: `attribute :version, :string` and the `key_value` map stay as they are, only `nil` becomes reachable, so no index migration follows and no relaton index needs regenerating. `number` was already a plain `:string` and already the relaton bsearch key — there is no IANA/BIPM/W3C-style `root.number` defect here. Verified over the whole published corpus: `to_s`, `to_urn` and the URN round-trip are **byte-identical on all 88,464 rows** before and after, with 0 empty `root.number`. 3GPP's `spec/pubid/partial_ref_spec.rb` entry moved from the laggard `omits: []` to `{ ref: "3GPP TS 23.207", omits: %i[release version] }`, leaving **AMCA as the only remaining laggard**. The new bare/partial forms are NORMALIZING for the `3GPP ` prefix (`3GPP TS 23.207` renders back as `TS 23.207`, since `with_publisher` defaults to false for backward compatibility — **not** because the relaton id lacks it: the relaton-data-3gpp docidentifier is `3GPP TR 21.905:REL-10/10.0.0`, the 3GPP cover page prints `3GPP TR 21.905 V10.0.0`, and only the data file names omit the prefix. A key generator (relaton-api-js `tools/gen_corpus.rb`) must use `to_s(with_publisher: true)` to agree with pubid-ts `laneCanonical()`), so per the `CIPM/2005-06(REV)` precedent they live in `spec/pubid/tgpp/identifier_spec.rb`, **not** in the byte-exact `spec/fixtures/tgpp/identifiers/pass/`. **Pre-existing and out of scope:** `Pubid.parse` resolves only `:urn` and `:mr_string` inputs and raises for a human string in *every* flavor, so `Pubid.parse("3GPP TS 23.207")` does not route — consumers call `Pubid::Tgpp::Identifier.parse` (or pass `pubid_class:`) directly. (hand-off: tgpp-bare-reference-parse; consumer follow-up: relaton__relaton__3gpp-consume-index-v2.)

## `all_parts_edition_keys` missed `release`

`Identifier.all_parts_edition_keys` defaults to `%i[date year edition
version]`. 3GPP's edition/version identity is split across two
attributes: `version` is in the default list, but `release` (e.g.
`"REL-4"`) is not, so `"3GPP TS 23.207:REL-4/4.0.0".to_all_parts` kept the
release token and failed to match `"3GPP TS 23.207:REL-5/5.0.0"` under
`#===`. Fixed with `Pubid::Tgpp::Identifier.all_parts_edition_keys` (`super
+ %i[release]`) — unlike OGC's `year`, nothing else 3GPP declares needs to
come OUT of the default list, so this is a pure addition. Locked by
`spec/pubid/tgpp/all_parts_spec.rb` and
`spec/pubid/all_parts_edition_keys_audit_spec.rb`.

## Related rule in the root file

3GPP's `parts` attribute produced the rule that a `collection: true` attribute needs `initialize_empty: true`. That rule applies to every flavor, so it stays in the root `CLAUDE.md`, not here.

## Subset match: strict attributes

Read `docs/SUBSET_MATCH.md` first. `===` reads a nil part of the reference as
a wildcard, which is wrong for the attributes below: the flavor models a nil
value as "this document has none". They are declared with `subset_strict`, so
`===` compares them exactly and a stated collection is not a prefix. A caller
that does want every part of a document sets `all_parts` on the reference, or
keeps `#matches?(other, ignore:)`.

- **`suffix` and `parts` are strict** (`lib/pubid/tgpp/identifier.rb`).
  `TS 29.198 === TS 29.198-04-1` and `TR 00.01 === TR 00.01U` are both
  false. `parts` is the flavor's `collection: true, initialize_empty: true`
  attribute, so a part-less identifier holds `[]` on both construction
  paths and the strict comparison treats that `[]` and a nil alike — the
  same asymmetry the `initialize_empty` note above is about, seen from the
  matching side. relaton had two committed specs breaking on this.

- **The flavor key is `:"3gpp"`, not the derived `:tgpp` (pubid#644)**: `PrefixesSupport#prefix_flavor_key` derives the key from the Ruby constant's name (`Pubid::Tgpp` → `:tgpp`), but the external key is "3gpp" — the registry registration, the `pubid:3gpp:*` `_type` namespace and the `urn:3gpp:` URN namespace all spell it with the digit. The derived mismatch made `Pubid.prefix_flavors` attribute the "3GPP" prefix to a key **nothing is registered under**, so the router's routing table resolved `Registry.get(:tgpp)` to `nil`, `candidates_by_prefix`'s `compact` silently dropped the owner, and `Pubid.parse("3GPP TS 38.101")` — which `Pubid::Tgpp.parse` handles fine (the prefixed spelling is a normalizing parse; canonical render drops the publisher, `with_publisher: true` puts it back) — lost its prefix-owner fallback and raised. The fix is a one-line `prefix_flavor_key` override in `lib/pubid/tgpp.rb` returning `:"3gpp"`; `Pubid.prefix_flavors["3GPP"]` now reads `[:\"3gpp\"]` and `Registry.canonical_name(Pubid::Tgpp)` answers the real key. The registry-driven tripwire `spec/pubid/parse_routing_spec.rb` ("resolves every prefix table entry to a registered flavor module") is the guard that turns any future key/registry mismatch of this shape red at the table level.

## The legacy named-tree version emission (from_hash)

The parsanol 1.3.111 edition-2 emission serialized the grammar's per-digit
`version` tree as the node list alone — the unnamed "." literals never
reached the stored row — and the 3gpp crawler of that era wrote ~89,000
published `relaton-data-3gpp` rows with
`version: '[{digit: "3"}, {digit: "0"}, {digit: "0"}]'` where the document's
version is `3.0.0`. Rendered verbatim the row printed the node hashes and the
print never re-parsed (the relaton corpus gate's Law 1a; run 42204581379,
~22,000 NEW 3gpp fidelity failures). `Identifier.from_hash` now assembles the
digits back into the three-segment version (see `Pubid::LegacyTreeValue` for
the emission shape and `assemble_legacy_tree_version` for the rule): the
release names the version major for the legacy year-releases (REL-99 → 3.x.y)
and for `REL-<n>`; otherwise a two-digit leading pair wins when it is a
plausible major (≤ REL-21) and a leading zero is always the minor's. The
segmentation was validated against the index's own clean rows — the crawler
wrote both forms per document, 89,223 pairs, 165 irrecoverable (identical
digit tuples whose documents genuinely differ, e.g. `1.10.0` vs `11.0.0`
from `[1,1,0,0]`); the deterministic choice there still parses and
round-trips. Current parses are unaffected: the runtime binds `version` as a
scalar, so only deserialization of those legacy rows reaches the assembly.
Locked by `spec/pubid/tgpp/legacy_tree_version_spec.rb`.
