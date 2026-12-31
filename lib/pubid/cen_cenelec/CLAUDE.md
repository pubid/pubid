# CEN/CENELEC flavor notes

CEN/CENELEC supplements, adopted norms, equality and the relaton matching contract.

Read these notes before you change `lib/pubid/cen_cenelec/` or `spec/pubid/cen_cenelec/`. The root `CLAUDE.md` keeps the cross-flavor contract that every flavor obeys.

- **The catalogue's source-designation tail normalizes (pubid#920).** The BSI storefront prints an adopted norm's origin designation in parentheses and marks the row `AS` (`CEN ISO/TS 15694 (ISO/TS 15694:2004) AS`). `Parser.normalize_input` (`SOURCE_DESIGNATION_TAIL` / `strip_source_designation_tail`) folds the tail onto the canonical designation, borrowing the source's year when the designation carries none (`CEN ISO/TS 15694:2004`). The parse is a normalizing one (`to_s` differs from the input) and no grammar artifact changed. Locked by `spec/pubid/cen_cenelec/source_designation_spec.rb`.
- **Six defects blocked the relaton CEN migration, and the parse was not one of them.** The relaton CEN flavor scrapes `standards.cencenelec.eu` and has no index, so it needs only `parse`, `exclude` and `matches?`. 63 of its 67 references rendered correctly, but the other surfaces failed: (1) `ENV 1613:1995` and `ES 59008:2000` rendered as `ENV/ENV …` and `ES/ES …`, because the renderer knew only CWA, HD and CR as publisher-types (BSI inherited it: `DD ENV 206:1992`, `PD ES 59008-1:2000`); (2) every consolidated identifier (`EN 285:2015+A1:2021`) raised on `exclude`, `to_hash` and `matches?`; (3) an adopted norm lost its CEN supplement (`CEN ISO/TS 21003-7:2008/A1:2010` → `CEN ISO/TS 21003-7:2008`, and 8 fixture lines such as `EN ISO 13485:2016/AC:2016`); (4) `to_hash` raised on every supplement and on every adopted norm; (5) **any two amendments were `==`**, so `matches?` on an amendment was always true; (6) `from_hash` raised on every CWA, HD, CR, ES and ENV document. The single constant `Pubid::CenCenelec::PUBLISHER_TYPES` (`CWA HD ES CR ENV`) now drives both the builder's class choice and the renderer. `spec/pubid/cen_cenelec/relaton_blockers_spec.rb` locks all six. (hand-off: `metanorma__pubid__cen-cenelec-relaton-blockers`.)
- **The supplements left the legacy `Identifiers::Base`.** `Amendment`, `Corrigendum`, `Fragment` and `ConsolidatedIdentifier` descended from `Identifiers::Base`, which declares a `publisher` String collection, `year`, `parts`, `type` and a hand-written `==` that compared only publisher, number, parts and year. A supplement sets none of those, so `EN 13250:2000/A1:2005 == EN 99999:1990/A7:1991` was true. They now descend from the shared `Pubid::CenCenelec::Identifier`, and `base`/`identifiers` are typed to that class (polymorphic), so a base can be a `SingleIdentifier`, an adopted norm or another supplement. The custom `==` is deleted; lutaml's attribute-wise `==` compares the whole object. `Identifiers::Base` itself stays, because it is Category B (`spec/pubid/identifier_hierarchy_spec.rb`), but no concrete type descends from it now. The top-level `SupplementIdentifier` (a subclass of it that no builder created) and its `UrnGenerator#generate_supplement_urn` branch were deleted: both still read the old `amendment_number`/`amendment_year` names. **The `:human` format registry moved to `Pubid::CenCenelec::Identifier`**: it was registered on `SingleIdentifier` and `Identifiers::Base` only, so a re-parented supplement rendered as `""`.
- **The deleted readers were the landmine, not a convenience.** `ConsolidatedIdentifier` defined `publisher`, `number`, `year`, `parts` and `type` readers that delegated to the first member, and `AdoptedEuropeanNorm` defined `number`, `year`, `date`, `parts` and `part` readers that delegated to the ISO/IEC document. Each name is a lutaml attribute, and `#exclude` and the serializer read every attribute through its reader: the consolidated one reached `EuropeanNorm#parts`, which does not exist, and the adopted one wrote the ISO values a second time at the top level of the hash. Read the document through `#base_document`, `#drop_supplements` or `#root` instead. The supplements expose `supplement_type`, and their ordinal and year as plain `number` / `year` — the same names BSI's supplements use (the `supplement_number` / `supplement_year` aliases were deleted; see the matching-primitives bullet in CLAUDE.md). **Consequence:** a supplement's own `publisher` is now nil; use `base_document.publisher`.
- **BSI read through the deleted readers.** `Bsi::Identifiers::AdoptedEuropeanNorm#number` (and `year`, `date`, `parts`, `part`) delegated to its adopted document, and for `BS EN ISO 11819-1:2023` that document is a CEN adoption, whose number came from the deleted reader. A private `delegate_target` now reads through the CEN adoption to the ISO standard. `subpart` keeps reading the CEN object, as before. A replay of all 1,501 BSI pass fixtures against `main` gave byte-identical `to_s`, `to_urn`, `to_mr_string`, class and `root.number`, except 5 repaired doubled publishers and 2 fragments (`BS EN IEC 61535/AMD1/FRAG1`) whose `root.number` changed from `"1"` to `"61535"`.
- **The year rule is BSI's, plus a CEN key (decided with the user).** `exclude(:year)` removes only the base document's year: `EN 13250:2000/A1:2005` → `EN 13250/A1:2005`, `EN 285:2015+A1:2021` → `EN 285+A1:2021`. The key `:supplement_year` removes the supplement's own date instead, and the month goes with the year, so a `/AC:2016-11` does not keep a month with no year. ISO and IEC behave differently: there each layer keeps its year in `date`, so `exclude(:year)` removes every year. The CEN rule lets relaton keep the base year strict and make the amendment year optional. **The mechanism used to be a per-flavor `#exclude` override; it is now the shared base class** (`metanorma__pubid__exclude-recursion-depth` hand-off, `lib/pubid/bsi/CLAUDE.md`'s "The `exclude` recursion boundary"). `::Pubid::Identifier#exclude` itself now protects the attributes a class names in `self.supplement_date_attributes` (`%i[year]` on `Amendment`, `%i[year month]` on `Corrigendum`, empty on a document — and empty on every flavor that doesn't override it, so this is a no-op everywhere else) from a bare `:date`/`:year`, or clears them instead when `:supplement_year` is passed. `Pubid::CenCenelec::Identifier#exclude` was deleted; the base #exclude still passes every key on to nested identifiers, so the members of a consolidated identifier follow the rule. **relaton ignore mapping**: a query with no part adds `%i[part subpart]`, a query with no base year adds `:year`, a query with no amendment year adds `:supplement_year`; `exclude(:year, :supplement_year)` gives the fully undated `EN 285+A1`.
- **The builder has one supplement path.** `Builder#build` builds the base document first (`build_base_document`: adopted norm, ENV adoption, implicit IEC adoption or plain identifier), then wraps it: a `/` supplement makes a standalone `Amendment`/`Corrigendum`, a `+` supplement makes a `ConsolidatedIdentifier`. The adopted branches used to return early, which is how they lost the supplement. The implicit IEC adoption (`EN 60xxx` → `EN IEC 60xxx`) now runs only when there is no supplement, because it rebuilds the identifier from the bare number and dropped a `+A1` the same way. An empty captured number or month is stored as nil (`present_string`), because `to_hash` drops `""` and `from_hash` then gives nil. A mixed `/` and `+` form keeps only the first `/` supplement; that gap is older than this change and is not fixed.
- **The adopted norm holds a `Components::Publisher`.** The builder passed `publisher: ["EN"]`, an Array, into a `Components::Publisher` attribute, and the renderer joined it; `to_hash` raised and the URN and MR printed the Array's `inspect`. The second publisher of a `CEN/CLC` adoption goes in `copublishers`, set only when present (an empty collection becomes nil after a round trip). `lib/pubid/bsi/builder.rb` constructs this class too and now takes the `EN` default. An ENV adoption (`ENV ISO 11079:1999`) now carries the publisher `ENV`, not the `EN` default.
- **A CEN supplement's year is a string.** `year` is `"2005"`, not `2005`, since it became a `:string` attribute (see the wire-shape bullet below). BSI's supplements were later aligned to the same type, so a caller comparing years across the two flavors compares like with like.
- **A publisher-type does not write its publisher (decided with the user).** `SingleIdentifier.default_publisher` is the type token for the five `PUBLISHER_TYPES` classes (`CenWorkshopAgreement` CWA, `HarmonizationDocument`/`CenelecHarmonizationDocument` HD, `CenReport` CR, `EuropeanSpecification` ES, `EuropeanPrestandard` ENV) and EN for every other class. `to_hash` leaves out a value equal to its default, so `CWA 14050-21:2000` is `{"_type" => "…cen-workshop-agreement", "number" => "14050", "part" => "21", "year" => "2000"}`: `_type` already names the publisher. An adopted norm is a European Norm, so `HD IEC 60364-8-81` and `CR ISO 13434:1999` still write `"publisher" => "HD"`/`"CR"`, and a TR, TS or Guide still writes `CEN` or `CLC`, which is real information. After this, every key left in a CEN hash carries information.
- **A draft stage serializes as one code (decided with the user).** `prEN 1234:2020` wrote three nested components, `type`, `stage` and `typed_stage`, each a copy of one entry of the stage registry (with its name and harmonized stages). It now writes `"stage" => "pren"` (`fpren` for FprEN), as ISO (`"dis"`) and IEC (`"cd"`) do. `Pubid::CenCenelec::Identifier.compact_hash` writes the short form only when the three components are exactly what the registry entry gives, so the round trip stays exact; `inflate_scalar_components` rebuilds them with `CenCenelec.locate_stage_by_code`, and the nested form still reads. `compact_hash` is a new class hook on `Pubid::Identifier` (no-op by default) that the canonicalizer calls for every identifier, nested ones included, so the stage of a `base` is short too. **The slug now names the stage**: `prEN 1234:2020` and `FprEN 1234:2020` both slugged `en.en.1234.2020` (the shared `mr_type` gives the type code `en`); a CEN `mr_type` override gives `en.pren.1234.2020` and `en.fpren.1234.2020`. **An adoption keeps its draft stage**: `prEN ISO 1234:2020` rendered as `EN ISO 1234:2020`, because `build_adopted_identifier` dropped the `type_with_stage` capture. It now stores the three stage components, the renderer prints `prEN` in place of the publisher, and the URN appends the stage as the base URN does (`urn:cen:en:iso:1234:2020:stage.proposal`).
- **The adopted document is `adopted`, in CEN and BSI together (decided with the user).** CEN `AdoptedEuropeanNorm`/`EuropeanPrestandard` (and the unused legacy `Identifiers::Base`) and BSI `AdoptedEuropeanNorm`/`AdoptedInternationalStandard` renamed `adopted_identifier` to `adopted`, the name GOST `IdenticalAdoption` already used; one rename across both flavors keeps a BSI-over-CEN chain on one name (`BS EN ISO 11819-1:2023` → `bsi.adopted.adopted`). The hash key follows (`"adopted" => {…}`). Nothing outside pubid read the old name and no published index stored it, so no alias is kept. The collections GOST `Harmonized#adopted_identifiers` and IEEE `AdoptedStandard#adopted_identifiers` keep their name: `relaton-data-ieee` stores 64 rows with that key.
- **The `type` default of a typed leaf is a component.** Nine leaves declared `default: -> { self.class.type[:key] }`, a bare Symbol such as `:cwa`, in a `Components::Type` attribute. `to_hash` dropped it as a default, and `from_hash` raised when it cast the Symbol. `SingleIdentifier.default_type` returns `Components::Type.new(abbr: type[:short])`, the same value the parser sets for `CEN/TR`. `to_hash` still omits it, and now also omits the `type` of TR, TS and Guide, which equals the default. No CEN index exists, so no stored row changes.
- **The wire shape is flat (decided with the user).** A supplement uses the same keys as a document: the inherited `number` holds the amendment, corrigendum or fragment number, and `year`/`month` are `:string` attributes (they were `amendment_number`, `amendment_year`, `corrigendum_*` and `fragment_number`, with Integer years). `EN 13250:2000/A1:2005` → `{"_type" => "…amendment", "base" => {…, "number" => "13250", "year" => "2000"}, "number" => "1", "year" => "2005"}`; `…/AC:2016-11` adds `"month" => "11"`. The `publisher` is a bare string and `copublishers` a list of strings (`"publisher" => "CEN", "copublishers" => ["CLC"]`). **This is CEN-only on purpose.** `Pubid::Identifier.flat_scalar_components`/`flat_scalar_fields` are now class methods over the shared tables, and `Pubid::CenCenelec::Identifier` merges `publisher`/`copublishers` into them; the shared canonicalizer gained collection support for this. A shared entry would also flatten ANSI, BSI, IDF and some IEEE hashes, and `relaton-data-ieee` is a published index. `from_hash` still reads the nested `{"body" => …}` form. A base document with a month still writes `"date" => {"year", "month"}`, because only a single-field component flattens. **A consolidated identifier writes its base once**: the members after the first carry no `base` (the builder used to copy it into each), so `EN 285:2015+A1:2021` is `{"identifiers" => [{EN 285:2015}, {"_type" => "…amendment", "number" => "1", "year" => "2021"}]}`. A member's `base_document` is therefore itself; walk the consolidated identifier instead.
- **URN and MR of the wrappers are new.** Every amendment had the URN `urn:cen:en`, and the 165 distinct fixture identifiers had only 130 distinct URNs. Now: `EN 13250:2000/A1:2005` → `urn:cen:en:13250:2000:amd:1:2005` / `en.13250.2000_amd.1.2005`; `EN 285:2015+A1:2021` → `urn:cen:en:285:2015:plus:amd:1:2021` / `en.285.2015_plus-amd.1.2021` (the `plus` marker, as in IEC, keeps it apart from the standalone `/A1:2021`); `EN 60038 AMD1 FRAG2` → `…:amd:1:frag:2`; an adoption uses its publisher and the adopted document's MR string (`CEN ISO/TS 21003-7:2019` → `urn:cen:cen:iso:ts:21003-7:2019` / `cen.iso.ts.21003-7.2019`). An unnumbered corrigendum has no number segment (`EN 13254:2000/AC:2003` → `…:cor:2003`). Over the fixture corpus, 187 distinct identifiers now give 187 distinct slugs and URNs.
- **The fixture spec was dead.** `spec/pubid/cen_cenelec/fixtures_spec.rb` globbed `../../../fixtures/…` and ran 0 examples. It now has the `spec/pubid/csa/fixtures_spec.rb` shape (tripwire, zero failures per file, conservation against `full/*.txt`). `full/cen.txt` now carries the relaton corpus. The three grammar gaps `prEN 13306 rev`, `prEN 285 rev` and `EN 285:2015/FprA1` are recorded in `fail/`; relaton skips them, because they are catalogue hits and not caller references. The regeneration also rewrote the `fail/` class column to `Pubid::Errors::ParseError`.
- **`Pubid::TypeResolver` could not resolve a CEN `_type`, which was older than the blocker fixes.** The polymorphic name is `pubid:cencenelec:…` (the module name), but the registry knows the flavor only as `cen_cenelec` and `cen`, so `Pubid::Registry.get("cencenelec")` was nil. `Pubid::CenCenelec::Identifier.from_hash` worked, because the flavor's own `polymorphic_type_map` resolves the type first, but `Pubid::Identifier.from_hash` on a CEN hash and a CEN identifier nested in another flavor's `::Pubid::Identifier` attribute (BSI `AdoptedEuropeanNorm#adopted`) deserialized as the abstract root. The flat publisher made this visible: the root cannot cast `"CEN"` into a `Components::Publisher`, so the wrong result became a raise. `TypeResolver#flavor_by_module_segment` now falls back to the registered module whose constant gives the segment; CEN is the only flavor with the mismatch (3GPP forces `pubid:3gpp:`). BSI round trips over its pass fixtures went from 815 to 865, and `KNOWN_ROUND_TRIP_FAILURES` for BSI from 647 to 597.
- **Still open, pinned nowhere as correct:** `HD IEC 60364-8-81 ED1` drops `ED1`; `EN 60038 AMD1 FRAG2` renders as `EN 60038/A1 FRAG2`; `root.number` of an adopted norm is the ISO `Components::Code` until ISO is retyped (tranche 3 of the `number` retype).

## CEN is the remaining `adopted` camp

BSI moved its adoption wrappers to the uniform `base` accessor (`lib/pubid/bsi/CLAUDE.md`); CEN did not, and this records the shape so the next branch does not have to re-survey it.

Three classes still name the parent slot `adopted`:

- `Identifiers::AdoptedEuropeanNorm` and `Identifiers::EuropeanPrestandard` — both carry a hand-written `#root` walking `adopted`, and an `mr_number_with_part` that puts `adopted.to_mr_string` where the number goes. So the index key and the slug are correct; only the accessor's name diverges, and `id.base` reads nil on both.
- `Identifiers::Base`, the legacy second root — its `adopted` is typed to CEN's own `Base`, **not** `::Pubid::Identifier`, so it cannot hold a cross-flavor adoption at all, and it has no `#root`. It is rarely instantiated (`SingleIdentifier` is the live branch), which is why nothing has tripped over the narrow type.

CEN is a harder rename than BSI was for one reason: `Pubid::Bsi::Builder` constructs a `CenCenelec::Identifiers::AdoptedEuropeanNorm.new(adopted: …)`, and `Bsi::Identifiers::AdoptedEuropeanNorm` used to read `target.adopted` through one CEN layer. The first of those two call sites is still there.

Note the asymmetry a rename must preserve: a BSI `AdoptedEuropeanNorm` now exposes `base`, and the CEN object it holds still exposes `adopted`, so a two-layer walk reads `id.base.adopted`. `#root` recurses through both regardless, which is why it — and not a delegation — is the right thing for a consumer to call.

## Subset match: strict attributes

Read `docs/SUBSET_MATCH.md` first. `===` reads a nil part of the reference as
a wildcard, which is wrong for the attributes below: the flavor models a nil
value as "this document has none". They are declared with `subset_strict`, so
`===` compares them exactly and a stated collection is not a prefix. A caller
that does want every part of a document sets `all_parts` on the reference, or
keeps `#matches?(other, ignore:)`.

- **`type`, `stage` and `typed_stage` are strict**
  (`lib/pubid/cen_cenelec/identifier.rb`). A published European Norm holds
  all three at nil, so a nil one means "published", not "any stage":
  `EN 1325 === prEN 1325` and `EN 1991 === ENV 1991-2-2` are both false,
  while `EN 1325 === EN 1325:2001` still holds. The three move together
  because they repeat one entry of the stage registry — the same fact that
  lets `compact_hash` write them as a single `"stage" => "pren"` and
  `inflate_scalar_components` read them back, which is why the strict
  comparison survives a `from_hash` round trip.
- The hand-off `subset-match-nil-means-none` called this a CEN-grammar
  decision, on the reading that a published norm should carry a published
  stage by default. It is fixed at the matching layer instead: no grammar
  change, no index re-crawl.

## `locate_type` and `CenelecHarmonizationDocument`

`CenCenelec.locate_type` returns the **first** class in `identifier_types`
whose `type[:key]` matches, and `identifier_types` reads
`Identifiers.constants`, whose order Ruby does not guarantee.
`CenelecHarmonizationDocument` shared the key `:hd` with
`HarmonizationDocument`, and its autoload was misspelled
(`CENelecHarmonizationDocument`), so it joined the list only when something
else had loaded its file before the list was memoized. Then `HD 123:2020`
could build the CENELEC class: 6 CEN examples failed in one spec order only,
exposed by the pubid-URN GOST wave, not caused by it. The autoload is fixed
and the class has its own key `:chd` (the token `docs/URN-SCHEMES.adoc`
gives it); `spec/pubid/cen_cenelec/type_key_spec.rb` loads the class and
rebuilds the list, so it does not depend on order. **Every type key in a
flavor must be unique**; ANSI has the same shape (`Standard` and
`AmericanNationalStandard` both declare `ans`) and is not checked here.

## pubid-scheme URN (issue #670)

`lib/pubid/cen_cenelec/pubid_urn_schema.rb` completes the partial schema
the GOST wave landed; rulings in `docs/URN-SCHEMES.adoc`
(`[[urn-cen_cenelec]]`). Every atom added after that wave sits after the
ones it placed (`subpart-` between `part-` and `year-` never fires on
them; `dateyear-`/`datemonth-` after `month-`), so a GOST-nested URN
encodes identically. The nested `type`/`typed_stage` of an EN whose stage
is not in the registry stays unplaced — no parse makes that shape today,
and it keeps raising "does not place" instead of a silent drop.

- **The consolidated bundle states `consolidates` (issue #806)**: `ConsolidatedIdentifier` includes `Components::Relation::ConsolidatedEdge` — one `amends`-style edge toward `identifiers.first` on the additive `relations` wire key (CEN has no `key_value` block, so the key serializes by default; the URN schema carries the `edges-` atom). Equality skips the key, so stored rows round-trip byte-identically. The nested CEN node's edge also reaches GOST/BSI adoptions that nest a consolidated EN.

## The harmonization document's sheet and part separator (pubid#826)

A CENELEC harmonization document carries a **sheet** column and prints its
part with a **dot** in the sheet series: `HD 120 S1:2003`, `HD 21.11 S1:2001`
(HD 21, Part 11, Sheet 1), `HD 384.7.711 S1:2003`. Both are the printed
surface of this flavor's own designation — the EVS shop prints them bare in
its Base Documents — so they live here and every adoption of an HD (EVS, and
any national prefix) inherits them.

- `sheet` (the ordinal alone, `"1"`) renders as ` S1` between the number and
  the date, and keys `sheet`/`sheet-1` in the two URNs.
- `part_separator` is a **spelling facet** (`equality_ignored`, default `-`):
  `HD 21.11 S1:2001` and `HD 21-11 S1:2001` are one document that prints two
  ways, exactly like EVS's `EVS-EN` / `EVS EN`. The default is dropped by
  `to_hash`, so no existing row moved.
- The dotted face **repeats** the part rule (`HD 384.7.711` is three parts),
  so `cast(:parts)` joins the levels with the separators they print with
  instead of reading the first — reading the first silently rendered
  `HD 384.7 S1:2003`.
- `guard_hd_faces!` rejects both on every other publisher ("EN cannot carry a
  sheet"), the same guard `"EN" cannot be "TR"` is: the grammar models the
  printed surface, the model states where a face belongs.

## The supplement run builds left to right (pubid#826)

`build_supplement_run` replaced `has_slash_supplements?` +
`extract_supplements` + `build_standalone_supplement`. The old dispatch read
a run containing **any** slash item from its first item only, so
`EN 13480-2:2017+A1+A2+A3+A7:2020/A8:2021` (a CEN printing, sold by EVS)
parsed and **silently dropped** everything after `+A1`, and
`EN 71-1:2011/A1/A2/A3:2021` lost `/A2/A3:2021` the same way.

The rule now: walk the run in printed order — a `+` item joins the
consolidated bundle of the document before it, a `/` item wraps that
document as a standalone amendment/corrigendum. A pure plus run is the
consolidated bundle it always was and a single slash item is the standalone
wrapper it always was, so no existing row moved; the shapes that moved are
the ones that were being truncated.

## The implicit IEC adoption keeps its year (lane keys)

`build_implicit_adoption` parsed `"IEC #{number}"`, so `EN 60052:2003` lost
its year: two editions had one `to_s`, one hash and one URN. It now parses
`"IEC #{number}:#{year}"`, so the year goes on the adopted IEC record, as in
the explicit `EN IEC 62115:2020`. `EN 60052:2003 == EN IEC 60052:2003`.
`Pubid::CenPfs::AdoptedBase.implicit` has the same fix. BSI (`BS EN 60477:1999`,
and the base of `BS EN 60065:2014+A11:2017`) and EVS reach this builder and
follow. The testsuite expected the drop; 14 cases are pending
(`conformance/pending.yaml`, hand-off `pubid__pubid-testsuite__lane-keys-render-gaps`).
Locked by `spec/pubid/lane_keys_render_gaps_spec.rb`.

**The printed bare-EN face (pubid#874).** The implicit adoption now records
the spelling facet `implicit_adoption` (equality-ignored, serialized when
true, like `part_separator`): `EN 60065:2014` stays the adoption of
`IEC 60065:2014` — same hash (plus the facet), URN
`urn:cen:en:iec:60065:2014`, and `==` to `EN IEC 60065:2014` — and renders
the printed bare form. `EN IEC 60065:2014` still renders the IEC token.
`from_hash` keeps the facet, so the face round-trips. The PFS twin
(`cen_pfs`, generated by the grammar's PFS Ruby generator for schemes in
its `IMPLICIT_ADOPTION_SCHEMES`) carries the same attribute and
`view_adopted` render; `bsi`, `evs` and `bsi_pfs` follow through the
coded CENELEC parse.

**The wave-2 sheet faces in the pubid URN (pubid#912 Tranche C).** The
`SheetRange` (`EN 60684-3-116 to 117:2003`) and `SheetIdentifier`
(`EN 100114-1/1:1994`) classes now have their atoms `range_sep` (`rangesep-`),
`range_end` (`rangeend-`) and `sheet_number` (`sheetnum-`), appended after
`damdyear-`, and their type tokens `srange` and `sheet`, so a BSI adoption
nested over a CEN sheet face emits its `urn:pubid:bsi:cencenelec.srange:…`
and `…cencenelec.sheet:…` forms and round-trips through `Pubid.parse_urn`.
