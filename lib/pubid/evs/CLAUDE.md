# EVS flavor notes

- **The wrapped document is `base`, the uniform parent accessor**: EVS shipped
  with `adopted_identifier`, the name the rest of the codebase already retired.
  The rename covers the Ruby attribute **and** the serialization key, so an EVS
  row now reads `{"_type" => "pubid:evs:national-adoption", "base" => {…}}`.
  **The name is load-bearing, not cosmetic.** `Pubid::Identifier#root` walks
  `base`, so every EVS identifier used to be its own root with a nil `number`,
  and relaton keyed all of them under the empty string `""` — the index-key
  defect this repository records for wrappers in many other flavors.
  `root.number` is now the origin standard's number (`"9001"` for
  `EVS-EN ISO 9001:2015/A1:2024`, through two wrapper layers, because `#root`
  recurses). `Renderers::Annotator#emit_tokens` also walks `base`, so
  `to_s(annotated: true)` now annotates the wrapped document instead of
  returning a bare string.
  **What moved and what did not**: `to_s`, `to_urn` and the identifier classes
  are unchanged; `to_hash` changes one key name, and `to_s(annotated: true)`
  gains spans. EVS has no published `relaton-data-evs` index, so nothing stored
  needs a migration — but the **pubid-testsuite corpus rows carry the old key**
  and report `canonical hash` for all 10 EVS cases until the flavor is
  re-exported. `to_mr_string` is still `""` for EVS (pre-existing: EVS supplies
  no `mr_*` hooks).
  Locked by the "uniform parent accessor" block in `spec/pubid/evs/evs_spec.rb`.

- **`from_hash` raised on every EVS hash — a raw default, not load order
  (pubid#383)**: `Pubid::Evs::Identifier.from_hash(id.to_hash)` raised
  `Lutaml::Model::InvalidFormatError` (`undefined method 'key?' for an instance
  of Symbol`). The cause was one line in
  `lib/pubid/evs/identifiers/national_adoption.rb`:
  `attribute :type, Components::Type, default: -> { self.class.type[:key] }`.
  The default was the Symbol `:evs_en`, not a `Components::Type`. The canonical
  `to_hash` drops a default-valued attribute, so no row carries `type`. On
  `from_hash`, lutaml finds no `type` key, resolves the default, and casts it
  into the component through `Components::Type.from_hash(:evs_en)`, which
  raises. The nested cross-flavor wrapped identifier was never the problem:
  it deserializes alone through `Pubid.from_hash`.
  **The fix landed on `main` in `ea6cab30`**, which gives EVS and all six IDF
  classes a `self.class.default_type` class method returning
  `Components::Type.new(abbr: type[:short])` — the cen_cenelec shape. Nothing in
  EVS reads `type` (builder, renderer, URN generator and URN parser), and `type`
  is still absent from the hash, so nothing rendered or serialized moved.
  **The issue thread called it process-shape dependent. It is not.** It raises
  in every load order tried (plain `require`, `Pubid.eager_load_flavors!`, CEN
  loaded first, BSI loaded first), and all 10 corpus cases raised on `main`,
  not only the one row the testsuite ledger names. The exporter looked clean
  because `Conformance::Generator#round_trips?` rescues `StandardError` and
  returns `false`, so a raise there never reached the report.
  **Do not read `self.class` inside the default lambda body.** lutaml calls the
  lambda with `instance_exec` when it has an instance, but calls it plainly
  (`options[:default].call`) when it has none, and `self.class` is then `Class`.
  A `default_type` class method keeps that resolution in one place.
  **Two specs guard the bug class, and they are complementary**:
  `spec/pubid/evs/from_hash_spec.rb` greps `lib/` for the one raw spelling, so a
  copy of that exact line fails fast; `spec/pubid/component_attribute_default_spec.rb`
  **evaluates** every component-typed default of every identifier class of every
  flavor, so a raw default of any spelling or component type fails, whatever
  flavor introduces it. Its `PENDING_RAW_DEFAULTS` table is empty today; an
  entry that starts to pass turns red, which is the signal to delete it.

- **The joint ISO/IEC org and a direct adoption's supplement faces are
  grammar work, not normalization (pubid#822)**: `evs_intl` read only
  `ISO`/`IEC`, and the EVS-level supplement list read only the EVS
  spellings (`AMD`, `COR`, ` AC`), so four corpus designations raised
  ParseError — `EVS-ISO/IEC 20000-1:2013`, `EVS-ISO 28000:2022+A1:2024`,
  `EVS-ISO 28000:2022/A1:2024`, `EVS-ISO 30301:2019/A1:2024`. An EN
  adoption never hit it because the CEN spine consumes `/A1`, `+A1`,
  `/AC` and `+AC` itself. A `Parser.normalize_input` rewrite (the CCSDS
  route, d3142d93) cannot carry these: `/A1:2024` and `+A1:2024` are both
  canonical printings and the separator is identity.
  **The artifact was re-baked in this repository** from its embedded
  source at grammar `0.4.0` (`data/parg/evs.json`). `pubid-grammar` main
  still carries `0.3.0`, so that repository owes a sync of
  `grammars/evs.parg` (the embedded `source` is the text to copy). A
  re-bake MUST resolve `use cen_cenelec` from the edition-2 source embedded
  in `data/parg/cen_cenelec.json` — the `data/parg/cen_cenelec.parg` beside
  it is the stale edition-1 text and bakes different `entries` — and MUST
  run on the CI toolchain (ruby 3.4.8, parsanol 1.5.1.0): `unicode_tables`
  is a Ruby stamp inside the checksum, so a bake on another Ruby is not
  byte-identical. Verified: the unmodified source reproduces the vendored
  file byte for byte on that toolchain.
  **Three grammar decisions, each locked by a spec**:
  - `"ISO/IEC"` is listed BEFORE `"ISO"` in `evs_intl` — ordered choice is
    decisive, so `"ISO"` first would claim the prefix and fail on the
    slash (the `bs1_publisher` shape in `iso.parg`).
  - the CEN-style `+A1` / `/A1` is a separate rule `evs_a`, not a widened
    `evs_amd`: the space spelling belongs to `AMD` alone
    (`reject "EVS-ISO 28000:2022 A1:2024"` in the grammar's self-test and
    in `spec/pubid/evs/designation_set_spec.rb`).
  - `evs_cor` reads `("COR" / "AC")` under `+` / `/`; the EN branch is
    unchanged because `cen_cenelec.identifier` is tried first and is
    greedy over its supplements.
  **URN**: the joint org takes the CEN copublisher spelling
  (`urn:evs:iso-iec:20000-1:2013`, `downcase.tr('/', '-')` as
  cen_cenelec/urn_generator.rb joins copublishers), and `UrnParser` now
  consumes the `plus` / `slash` / `amd` / `cor` segments after a direct
  adoption's body as well (the former `adopted_supplement`, now
  `supplement_faces`). The real corpus round-trips exactly through the
  URN: all 52 editions (`spec/pubid/evs/designation_set_spec.rb`).

- **The EVS fixture spec ran zero examples**: its glob pointed at
  `../../../fixtures/evs/identifiers/pass` — the repo root's `fixtures/`,
  which does not exist — so the 36 identifier rows of
  `spec/fixtures/evs/identifiers/pass/evs-en.txt` were never read. It is `../../fixtures/evs/identifiers/pass`
  now, with the GB tripwire ("finds the fixture files"). Activating it
  surfaced two things the dead spec hid:
  - `EVS-EN TS 16798-1:2019` is a *normalizing* row (the TS face drops,
    pubid ruling 2026-10-13); it is recorded in the `!input!rendered`
    pass-fixture shape now, and the examples read through
    `FixtureFileHelper#read_pass_fixture_entries`.
  - the legacy `urn:evs:` cannot round-trip the EVS-only supplement
    spellings (` AMD1`, `+COR`, `/COR`, ` AC`, `/NA` → `+NA`) nor the
    ETSI `V2.2.1` rows (the CEN URN drops the version and keeps the space
    of "302 326-2"). `lib/pubid/evs/urn.adoc` promises no round trip for
    it, so the fixture example asserts the shared URN-stability contract
    (`spec/support/urn_round_trip.rb`); the exact printed round trip
    through the URN is asserted on the real designations in
    `spec/pubid/evs/designation_set_spec.rb`.

## pubid-scheme URN (issue #670)

`lib/pubid/evs/pubid_urn_schema.rb`; rulings in `docs/URN-SCHEMES.adoc`
(`[[urn-evs]]`). The separators are facets; the draft marker and the
amendment/corrigendum columns are atoms. `draft_prefix` was a facet when the
schema landed; it became the `draftprefix-` atom because `prEVS-EN 100:2026`
is a draft, another document than the published standard, and a facet is
skipped by `==` and `===` (`equality_ignored` on `Pubid::Evs::Identifier`). An adoption of a European
document carries it along `base` and it keeps the CEN/CENELEC schema
(`EVS-EN 18216:2026` is
`urn:pubid:evs:cencenelec.en:18216:year-2026:na`); `intlorg-` covers an
adoption of an organization pubid does not model as a nested identifier.

## The three residual forms (pubid#826)

Three printed EVS forms raised on the EVS shop, and each landed where the
printed form belongs. **All three are grammar work** (pubid-grammar#176),
and every shape is read off `www.evs.ee` — the sitemap index was walked and
each cited product page's printed `h1` recorded.

- **The HD series** (`EVS-HD 120 S1:2003`, 128 blocked products): a CENELEC
  harmonization document carries a **sheet** column and a **dotted part**
  (`HD 21.11 S1` is HD 21, Part 11, Sheet 1). The shop prints them bare in
  its Base Documents (`HD 120 S1:1977`, `HD 603 S1:1994/A3:2007`), so both
  are the **CEN spine's own faces** (`sheet`, `part_separator` on
  `Pubid::CenCenelec::Identifier`) and the EVS adoption inherits them
  through `base`. The builder rejects them on every other publisher, as it
  rejects "EN TR". The sheet appears on 205 of 326 `EVS-HD` products
  (ordinals S1 144, S2 39, S3 15, S4 7) and on no other family.
- **`EVS/TS 1:2025`**: the `/` is a third value of the `separator` facet —
  the form the shop prints today (the only `EVS-TS` product left prints the
  slash). `guard_separator!` in the builder confines it to the typed plain
  standard; an adoption prints with its dash, so `EVS/EN …` raises.
- **The amendment chains** (67 blocked products): the EVS-level supplement
  list is a **collection** (`Pubid::Evs::Supplement`, BSI's `Supplement`
  precedent), not one slot per kind. The shop sells chains two to seven deep
  on the plain and direct-adoption families (`EVS 807:2016+A1+A2:2022`,
  `EVS-IEC 60050-131:2013+A1+A2+A3:2021`) and **interleaves the national
  annex** among them (`EVS-EN 1993-1-4:2006+A1+NA+A2:2021`,
  `+NA+A1:2019`), which the three optional slots could not express. The
  order is identity: the list renders, serializes and keys its URN in the
  captured order.
  **The model migration is deliberate**: the flat `amd_*` / `cor_*` / `na_*`
  attributes are gone; `supplements` is the one home (MECE). The
  corpus rows that carried them re-serialize; `to_s` and the official URN of
  every pre-existing row are unchanged.
  **An EN adoption's own "+" run still belongs to the CEN spine** (a
  consolidated bundle inside `base`); the EVS list holds only what the spine
  leaves behind — that is why `+A1+NA+A2:2021` splits into a CEN bundle
  (`+A1`) and two EVS supplements (`+NA`, `+A2:2021`).
- **`exclude(:supplement_year)` clears every own supplement's year**
  (`Pubid::Evs::Identifier#exclude`): `Supplement` is a value object, not a
  `Pubid::Identifier`, so the generic `#exclude` recursion never reached it
  (pubid#871). `EVS 807:2016+A1+A2:2022` gives `EVS 807+A1+A2`; a bare
  `:year` keeps the supplement years (`EVS 807+A1+A2:2022`), like a CEN/BSI
  amendment's own year. Every kind is cleared, matching pubid-ts
  `supplementUndatedNorm`.

**The mixed run was silently truncating** (`EVS-EN 13480-2:2017+A1+A2+A3+A7:
2020/A8:2021`, attested twice): `cen_cenelec/builder.rb` read a run with ANY
slash item from its FIRST item only, so the designation parsed and lost
everything after it. `build_supplement_run` now builds the run left to right
— a `+` item joins the consolidated bundle, a `/` item wraps the document
before it — which also gives the pure slash chain its nested-wrapper shape
(`EN 71-1:2011/A1/A2/A3:2021` is A3(A2(A1(base)))). A pure slash chain is
**not** attested on the shop; only the trailing-slash mixed run is.

**The embedded CEN import source is load-bearing at runtime.** The EVS
artifact resolves `use cen_cenelec` at LOAD time, and `Imports.merge!` reads
`<name>.parg` — so `data/parg/cen_cenelec.parg` must stay byte-identical to
the grammar repo's `grammars/cen_cenelec.parg`. A stale copy there (it was
the edition-1 text) leaves the artifact's checksum valid while the flavor
silently loses every rule the import gained. It is synced with this change.
