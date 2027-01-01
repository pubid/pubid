# BSI flavor notes

BSI wrappers, adopted norms and cross-flavor sets.

These notes were part of the root `CLAUDE.md`. Read them before you change `lib/pubid/bsi/` or `spec/pubid/bsi/`. The root file keeps the cross-flavor contract that every flavor obeys.

- **One EC representation**: BSI's Expert-commentary suffix is modelled *only* as an outer `Identifiers::ExpertCommentary` wrapper (never a boolean on the inner adopted norm), so `#base_document`/`#base` peel cleanly. The builder's adopted path (`build_adopted_identifier`) is the single place that wraps supplements + EC; `Builder#build` must **not** re-wrap the adopted branch (that caused a double-`ExpertCommentary` that broke `base`).

## From the root note "`number`/`part`/`subpart` retyped to `:string` — tranche 1 of 3 (ansi, api, bsi, cen_cenelec, idf, jcgm)"

**Hand-off `bsi-set-cross-flavor-type` is closed as a side effect, and a pin on `main` is what proved it.** A `BS ISO 20400 + …` set holds *ISO* identifiers, and BSI declared `number`/`part`/`subpart` as its **own** `Bsi::Components::Code`, so `to_hash` raised `IncorrectModelError` — the cross-flavor attribute-type bug already fixed once on `Ieee::Identifiers::AdoptedStandard`. Retyping the three attributes to `:string` **removes the offending type outright**: there is no longer a BSI-specific component for a foreign identifier to mismatch, so no widening was needed. **74 BSI ids that previously raised on `to_hash` now serialize**, and the set round-trips through `from_hash` to the same class, hash and `to_s`. Merging `main` turned its `expect { id.to_hash }.to raise_error` pin red, which is how this surfaced; it now asserts the repair. Note the set's `#root` still reaches an `Iso::Components::Code` until tranche 3 — `root.number.to_s` is what relaton keys on, so the index contract holds either way.

## From the root note "Wrapper index keys (`root.number`) — the number was already there, one level down"

**The second half of the `number` landmine is a plain method shadowing a real attribute reader**, and `Bsi::Identifiers::AdoptedEuropeanNorm` still has it (`#number`, `#date`, `#part`, `#subpart` all delegate to `adopted`, the attribute named `adopted_identifier` before the rename recorded in `lib/pubid/cen_cenelec/CLAUDE.md`) — pre-existing, deliberately not removed here because `bsi/urn_generator.rb` reads `identifier.number` generically and had no other source. It now has one: that generator falls back to `identifier.root.number`, which recurses where the one-level delegation did not. That alone repaired **80 identity-free BSI URNs** — every `AddendumDocument`, `SupplementDocument`, `BundledIdentifier`, `Set`, `CommitteeDocument`, `StandaloneAmendment` and `AdoptedEuropeanNorm` in the corpus emitted the bare `urn:bsi:bs` or `urn:bsi:dd`, i.e. one URN per publisher for hundreds of documents. **0 URNs got shorter**; a non-wrapper's `root` is `self`, so ordinary identifiers are untouched. Removing the shadowing delegations themselves is now unblocked but is left to a follow-up (hand-off `bsi-set-cross-flavor-type`), which also records that `AdoptedEuropeanNorm` fails the round-trip on *values* rather than keys.

## From the root note "Parse-failure error contract — uniform across every flavor"

**The unanchored/anchored mismatch that silently returned nil for 49 identifiers.** `Builder#build_adopted_identifier` (`lib/pubid/bsi/builder.rb`) chooses among adoption shapes. Its first branch tested

```ruby
if adopted_str_clean.match?(/EN\s+(ISO\/IEC|IEC|ISO)/)   # UNANCHORED
  iso_iec_str = adopted_str_clean.sub(/^EN\s+/, "")      # ANCHORED
```

`"CEN ISO/TS 12180-1:2007"` **matches** the test — the substring `"EN ISO"` sits inside `"CEN ISO"` — but the anchored `sub` finds no `^EN ` and changes nothing. The branch then asks whether the (unchanged) string starts with `ISO`/`IEC`, which `"CEN …"` does not, so `adopted_id` stayed `nil` and `build` returned `nil` for the whole identifier. Anchoring the test to `/\AEN\s+(ISO\/IEC|IEC|ISO)/` lets a `"CEN …"` string fall through to the `start_with?("EN", "CEN", "CLC", …)` branch, which hands it to `Pubid::CenCenelec.parse` — where it belongs, and which parses it correctly.

**Measured**: 49 `DD CEN ISO/…` / `PD CEN ISO/…` identifiers in BSI's own `pass/` fixtures returned `nil` on `main`. **48 now build**, with `to_s` byte-exact against the input, real URNs (`urn:bsi:dd:12180:-1:2007`), MR slugs and a non-empty `root.number` — so they now key correctly in relaton-index instead of keying `""`. The 49th, `PD CEN ISO/TS 19166:2025 - TC`, now **raises** `Parslet::ParseFailed`; that is the honest outcome, since it never parsed, and reclassification moved it from `pass/` to `fail/`.

**Two lessons worth more than the fix.** (1) An **unanchored test paired with an anchored repair** is a silent-nil generator: the test admits inputs the repair cannot handle, and every branch below then misses. Check that a guard and its remedy use the same anchoring. (2) The classifier had bucketed all 49 into **`spec/fixtures/bsi/identifiers/pass/nil_class.txt`** — a `pass/` file named after the *failure mode*, holding `!input!` lines with an empty rendered half. A fixture bucket named for a failure is a defect report that has been filed and ignored; the file no longer exists after reclassification.

Note the 48 recovered ids raise `IncorrectModelError` on `to_hash` — pre-existing and unrelated: **565 of BSI's 1497 ids already did on `main`**. They join that group rather than forming a new one.

## The wrapper-slot survey: which wrappers do not name their parent `base`

Moved here from the root CLAUDE.md's parent-accessor bullet, which keeps a one-line pointer (the root file is size-bounded by `spec/pubid/flavor_notes_spec.rb`). It is recorded under BSI because BSI is the flavor the survey led to converting; the CEN, IEEE and IEC halves are in their own notes.

**The root CLAUDE.md's uniform-`base` rule overstated its coverage, and the survey that measured the gap is worth keeping.** The `base_identifier` → `base` sweep did not reach the **adoption** wrappers: a later branch renamed `adopted_identifier` → **`adopted`** in CEN/CENELEC and BSI, a *second* name rather than the uniform one. `base_identifier` is genuinely gone (0 occurrences in `lib/`), but three camps remain, and telling them apart is the useful part. **Camp A — `adopted*` IS the parent slot**: `CenCenelec::Identifiers::{AdoptedEuropeanNorm,EuropeanPrestandard}` and the legacy second root `CenCenelec::Identifiers::Base` (whose `adopted` is typed narrowly to CEN's own `Base`, not `::Pubid::Identifier`); `Evs::Identifier#adopted_identifier`; and `Ieee::Identifiers::AdoptedStandard`, where `ieee_identifier` is the parent and `adopted_identifiers` the collection. **Camp B — `adopted*` is a sibling cross-reference and `base` is present, so it is NOT a divergence**: `Gost::Identifiers::IdenticalAdoption` (`base` = the GOST document, `adopted` = the foreign one) and `Gost::Identifiers::Harmonized` (`adopted_identifiers`); both define `def number; base&.number; end`, reading `base`. **Camp C — a parent slot under some third name**: `Pubid::BundledIdentifier#base_document` and `Iso::BundledIdentifier#base_document` (the **attribute shadows the `#base_document` method** of the matching primitives, and neither defines `#root`), `Ieee::Identifiers::{DualIdentifier,IecIeeeCopublished}`, `Iec::Identifiers::TestReportForm#cispr_identifier` — none of those four has `#root` — plus `Csa::Identifiers::Bundled#bundled_with`, `Cie::Identifiers::Bundle#ids` and the `identifiers` collections, which do. `Itu::Identifier#common_text_twin` is a co-published twin, not a parent.

**What the divergence costs, measured rather than assumed.** `BS ISO 8601:2019` and `NA to BS EN 1991-1-1:2002` kept a correct index key while `root` returned the *wrapper*, because a hand-written `#number` delegation repaired the one symptom the index looks at; `EVS-EN 18216:2026` keyed the **empty string** (fixed separately by renaming EVS's slot to `base`). So a `#number` delegation on a wrapper is not a fix — it hides the missing `#root` from the only test anybody runs. **BSI is now converted** — see the sections below, including why the delegations were removed even after pubid#379 had fixed the `to_hash` raise they caused, and the `Identifiers::RootIdentity` mixin that replaced them. **`Components::Adoption` (`lib/pubid/components/adoption.rb`) already models an adoption with a `base` slot** and documents itself as the union of the BSI/CEN/CSA/IEEE shapes — it is autoloaded and used **nowhere**, so the unification was designed and never wired up. Finally, `Iec::Identifiers::ConsolidatedIdentifier#base_document` returns `identifiers&.first` with no recursive `&.base_document`, unlike its BSI, CSA and CEN counterparts — a one-level peel where the others peel fully.

## Cross-flavor adoption `to_hash` (pubid#379)

**Cross-flavor adoption `from_hash` (pubid#379) — the empty-subclass disease, third occurrence.** `Pubid.from_hash(parse("BS EN 10077-1:2006").to_hash)` raised `IncorrectModelError: attribute 'date' value is a 'Pubid::Components::Date' but should be a 'Pubid::Bsi::Components::Date'` — on **to_hash**, before rehydration even began. The adoption wrappers (`AdoptedEuropeanNorm`, `AdoptedInternationalStandard`) delegate their `date` reader to the foreign identifier they wrap, whose date is the shared component; the outer attribute table demanded `Bsi::Components::Date`, an **empty subclass that adds nothing** (`class Date < Pubid::Components::Date; end`). The fix is the `bsi-set-cross-flavor-type` medicine verbatim — retype `date` on `Pubid::Bsi::Identifier` to `::Pubid::Components::Date` — which repaired every `BS EN …`/`BS ISO …`/`BS IEC …`/`BS EN ISO …` adoption AND the EVS national adoptions of the same family (the nested CEN dispatch itself was already correct: `apply_mappings` → `concrete_class_for` → `TypeResolver` routes the inner `_type` to CEN's class). The same mismatch on `type` broke the **BIP/PP/HB leaves** ("BIP 2225:2022" failed to_hash pre-existing on main) — their builders materialize a shared `Components::Type` — so `type` took the same retype, and the three now-redundant `attribute :date, Bsi::Components::Date` redeclarations on `BritishIndustrialPractice`/`PracticeGuide`/`Handbook` were deleted (the base now carries the declaration). `publisher`/`common_year` keep the BSI subclasses: nothing foreign ever flows into them, and the builder constructs the BSI types. **The pattern to remember for this flavor**: an empty `Bsi::Components::*` subclass on an attribute is a REJECTION RULE for foreign values, not a behavior — any attribute a wrapper delegates to a nested cross-flavor identifier must be typed with the shared component.

## The adoption wrappers hold the adopted document in `base`

This closes part 2 of hand-off `bsi-set-cross-flavor-type` — the shadowing delegations that branch deliberately left in place.

**Three names became one.** `AdoptedEuropeanNorm#adopted`, `AdoptedInternationalStandard#adopted` and `NationalAnnex#base_doc` are now all **`base`**, the uniform parent accessor. Nothing inherits from those three classes, so the redeclaration is not the determinism landmine; `base` was free on all of them, and `Identifiers::Amendment` had already declared `attribute :base` over the nil-returning method on `::Pubid::Identifier`. The wire key follows the attribute name (BSI declares no `key_value` block), so a stored row's `adopted:` / `base_doc:` becomes `base:` — there is no `relaton-data-bsi`, and no relaton gem reads `.adopted`, so nothing published needs regenerating.

**Everything else spelled `adopted_*` in `parser.rb` and `builder.rb` is a parse-tree key** (`adopted_string`, `adopted_org`), a different namespace, and stays. Two reads also stay because they touch **CEN's** attribute, not BSI's: `builder.rb` constructing a `CenCenelec::Identifiers::AdoptedEuropeanNorm`, and the old `delegate_target` that unwrapped one CEN layer.

**The delegations were the actual defect, not the name — but not the `to_hash` raise.** All three classes defined `#number`, `#date`, `#part` and `#subpart` as plain methods reading one level down, each shadowing a real lutaml accessor. `#date` returned the *adopted flavor's* `Pubid::Components::Date`, and that is what made `to_hash` raise — but **pubid#379 (above) had already fixed the raise by widening the attribute type**, and kept the delegations. This branch removes the delegations for the reasons that remained after #379: they made `id.base` nil and `#root` need overrides, they answered with a value for a plain member and nil for a wrapped one, and they re-emitted the nested document's `number`, `part` and `year` at the top level of every wrapper row. The #379 type widening stays necessary regardless — the BIP/PP/HB leaves still materialize a shared `Components::Type`.

**Deleting them moved identity onto `#root`, and that had to be done at every surface.** `to_s` was safe from the start — `render_adopted_european_norm` and `render_adopted_international_standard` read only `base`, `edition`, `reaffirmation_year` and the translation flags, never `number` or `date`. Two other surfaces did read them:

- **`urn_generator.rb`** already had `identifier.number || identifier.root.number`. A private `identity(attr)` now applies the same fallback to `part`, `subpart`, `date` and `year`. `#root` is `self` for a non-wrapper, so an ordinary identifier reads its own value and nothing moves.
- **the MR slug**: the base `mr_number_with_part` and `mr_year` read the receiver's own attributes, which a wrapper leaves nil. `Identifiers::RootIdentity` (`lib/pubid/bsi/identifiers/root_identity.rb`) is a two-method mixin — `root.equal?(self) ? super : root.mr_number_with_part` — included by the nine wrapper classes. It is a **mixin in nine named classes, not a prepend into every chain**: CLAUDE.md's annotated-rendering bullet records that inserting a module into every identifier's ancestors caused order-dependent nondeterminism, and this does not touch an unrelated chain.

**The four classes that needed it beyond the three renamed ones were found by measuring, not by reading.** Deleting the delegations first made `ConsolidatedIdentifier` (75 ids) and `ExpertCommentary` (17) slug the bare `bs`, because their own one-level `#number` delegations had been landing on the adoption's delegation. The mixin restored **the MR slug** for them exactly — and only that; `#number` and `#date` themselves are dealt with below. That in turn exposed a **pre-existing** collapse of the same shape — `AddendumDocument` (22), `BundledIdentifier` (27), `SupplementDocument` (18) and `Set` (1) already slugged the bare `bs` on `main`, i.e. **68 documents sharing one output FILENAME**; the mixin repairs those too.

**A one-level delegation is worse than none, so `ConsolidatedIdentifier` and `ExpertCommentary` lost theirs as well.** Their `#number` / `#part` / `#parts` / `#date` / `#year` read `identifiers.first` / `base` — one level. So the *same accessor* answered with the member's value when that member was a plain standard and with nil when it was itself an adoption. A code review caught that the mixin left this half untouched. Re-delegating through `#root` was rejected: for `date` it hands lutaml a foreign `Pubid::Components::Date` and reinstates the very raise this branch removes, and for `number` it puts back the duplicate top-level key. So the rule is now uniform and stated: **a BSI wrapper owns no identity; `#root` carries it, for every layer.** Measured consequence on the wire: 33 consolidated and commentary rows lose a top-level `number` and 25 lose a `part` — **every one a duplicate of a value still present in the nested member**, and `root.number` is unchanged for all 1501 ids, so no identity and no index key is lost. `spec/pubid/bsi/adoption_base_spec.rb` locks the rule over all nine wrapper classes: none may own an identity accessor, and each must resolve a non-empty `root.number`.

**One `collection: true` defect fell out, and it is the documented one.** `NationalAnnex#na_supplements` was `collection: true` with no default: the builder always passes an array, so a **parsed** NA held `[]`, while the serialized hash omits an empty collection, so a **deserialized** one held `nil` — and the two were not `==`. That is the 3GPP `parts` lesson in CLAUDE.md verbatim, with the same one-line remedy (`initialize_empty: true`) and the same blast radius: `#matches?` is `exclude(*ignore) == other.exclude(*ignore)`, so every index lookup of a supplement-less NA returned nothing, silently. `from_hash(to_hash) == id` rose by a further 10 ids.

**Verified by replaying a baseline captured from `main` after pubid#379, over all 1501 pass-fixture ids.** `to_s`, the identifier class and `root.number` are **byte-identical for every one**. URNs: 56 changed, **0 shorter**, distinct 1458 → 1463. MR slugs: 116 changed, **0 shorter**, distinct 1342 → **1402**, and the bare-`bs` bucket is empty. `urn:bsi:dd:11079` — the identity-free URN every `DD` adoption shared — is now `urn:bsi:dd:11079:1999`. `to_hash` raises stay at 0 (#379's work) and `from_hash(to_hash).to_hash == to_hash` stays at 1499; `from_hash(to_hash) == id` goes **1451 → 1461**, the ten `NationalAnnex` ids the `na_supplements` fix repaired. **The wire shape changes for 491 rows, all in six wrapper classes**: `adopted` (543) and `base_doc` (18) become exactly 561 `base`; `amendment_number`/`amendment_year` become `number`/`year`; and the wrappers' duplicated top-level `number`/`part`/`year` go. **No information is lost, and that was checked rather than inferred from the key tallies** (which net the removals against the renames): rebuilding every identifier from its new hash reproduces `to_urn` and `root.number` for all 1501 and `to_s` for 1500 — the one miss, `BS 2000-0:Addendum 1:1983`, rebuilds as `Addendum No.` on `main` too (an empty `addendum_type` that `to_hash` drops and `from_hash` restores as its default).

**One MR gap stays, pinned rather than fixed.** `mr_edition` (`lib/pubid/identifier.rb`) reads `edition.number`, but BSI declares `edition` as a plain `:string`, so `to_mr_string` raises `NoMethodError` for the **40** pass-fixture ids that carry an edition (`BS HD IEC 60364-8-81 ED1`). Unchanged by this branch, and the same crash CLAUDE.md records for BIPM, ASTM and IEEE. `spec/pubid/bsi/adoption_base_spec.rb` asserts the raise, so a fix turns it red.

**`KNOWN_ROUND_TRIP_FAILURES["bsi"]` does not move: it stays at 2**, where pubid#379 left it, in `spec/pubid/number_string_retype_spec.rb`. Earlier in this branch, measured against the pre-#379 `main`, it read 597 → 191; the merge replaced both numbers, and the exact-count convention of that file is what made the drift visible instead of silent.

## The attached amendment keys its ordinal as `number` and its year as `year`

`Identifiers::Amendment` held `amendment_number` / `amendment_year` while the `number` it inherits from `SingleIdentifier` stayed nil — the same private-name shape that `StandaloneAmendment` and `CommitteeDocument` were already converted out of. An amendment row now reads `number:` / `year:` like every other BSI row. `to_s`, `to_urn` and `root.number` are byte-identical for all 1501 pass fixtures.

**This does not make the ordinal a document number**, which was the objection to the change and is worth recording because it is nearly true. `number` holds `"1"` (or `"11"`, or `"AA"`), and the amended standard is reached through `base`, which `#root` walks — so `root.number` is `4592`, not `1`. The failure mode being avoided is real and this branch measured it elsewhere: `BS EN IEC 61535/AMD1/FRAG1` slugged `bs.1` on `main`, an ordinal read where a document number belongs. The guard is that **8 of the 114 attached Amendment objects in the corpus have a nil `base`** — the supplements of a national annex, built with `base: nil` — so for those, and only those, `root` is the amendment itself. They are never a top-level parse result (an attached amendment is always nested), so no index row is keyed from one; if that ever changes, those 8 are where to look.

**The year was originally moved into a declared `year` attribute, NOT the inherited `date` — since reverted, see "The `exclude` recursion boundary" below.** Both spellings produce the `year:` key — a `Bsi::Components::Date` flattens to `year` under the canonical scalar rule — but `#exclude` recurses into nested identifiers, so with the year in `date`, `exclude(:date)` on the consolidated identifier dropped the amendment's year too: `BS 7273-4:2015+A1:2021` excluded to `BS 7273-4+A1` instead of `BS 7273-4+A1:2021`. An amendment's year belongs to the supplement, not to the standard, and `spec/pubid/bsi/parse_gaps_spec.rb` had pinned exactly that. A declared `year` (the shape ashrae, bipm, gost, ieee, jis, nist and ogc use for their own edition year — unrelated to this fix, and unaffected by it) only ever solved half the problem: it protected against a bare `exclude(:date)`, not `exclude(:year)`, since the flat-scalar rule skips the `date` → `year` rename precisely when `year` is a real attribute. The general fix protects the *inherited* `date` directly, so `Amendment`/`Corrigendum` no longer need a bespoke `year` attribute at all.

**`supplement_number` / `supplement_year` were then deleted.** Once both supplement classes declared `number` and `year` under those names, the two methods were one-line aliases in every implementation — BSI and CEN alike. `supplement_type` stays: nothing else names the class, and relaton detects a supplement with `respond_to?(:supplement_type)`. This **is** a consumer break: relaton's BSI matching (`lib/relaton/bsi/bibliography.rb`) and CEN hit key (`lib/relaton/cen/hit_collection.rb`) called both aliases, so they must read `number` / `year` — hand-off `relaton__relaton__pubid-supplement-number-year`. **`Corrigendum` took the same conversion**, so `number` / `year` is now uniform across both supplement classes. It has **0 objects in the BSI pass-fixture corpus**, so the corpus replay proves nothing about it — the four forms that parse (`+C1:2016`, the year-less `+C1`, a corrigendum and an amendment together, and the `NA+C1:…` form) are exercised directly in `spec/pubid/bsi/adoption_base_spec.rb` instead, each asserting `to_s`, the URN and `from_hash(to_hash) == id`. One belief corrected while writing them: the unnumbered `+C:2016` form that CEN spells `AC` does **not** parse in BSI, so a nil ordinal is not a case to design for here; a nil `year` is.

**The year is a `:string`, and that settled a cross-flavor disagreement rather than only a cosmetic one.** The old `amendment_year` was an `:integer`, so an amendment row read `year: 2012` where a standard row reads `year: '2006'` — the same key name, two types, inside one consolidated identifier. Worse, relaton compares a supplement's year across flavors, and CEN's was the String `"2005"` while BSI's was the Integer `2012`. The base `#year` reader is `date&.year&.to_s`, and 6 of the 9 flavors with a real `year` attribute declare `:string`, so String is the contract. `Corrigendum` took the same `:string` `year`, so both supplement classes now agree with each other and with CEN. **This still holds after the `year` attribute was reverted to the inherited `date`**: the reader `date&.year&.to_s` still returns a String, so `amendment.year`/`corrigendum.year` and the `to_hash` `"year"` key are unchanged.

## The `exclude` recursion boundary: `supplement_date_attributes`

`Pubid::Identifier#exclude` recurses into every nested identifier (`base`, `identifiers`, …) at unlimited depth, which is right for a wrapper (its own date is nil; the real date lives on the document it wraps) and wrong for a supplement, which owns its own date. The `year`-not-`date` attribute described above was a partial dodge of this — it protected against a bare `exclude(:date)` but not `exclude(:year)`, because the top-level nil-ing loop matches by attribute *name*.

The general fix (`metanorma__pubid__exclude-recursion-depth` hand-off) promotes CEN/CENELEC's pre-existing `#exclude` override — which ran `super` then "put back" the supplement's own date unless `:supplement_year` was explicitly passed — into `::Pubid::Identifier` itself, as a class hook: `self.supplement_date_attributes` (default `[]`, meaning "protect nothing, recurse exactly as before"). `Amendment`/`Corrigendum` now declare `supplement_date_attributes => %i[date]` and use the **inherited** `date` component — no bespoke `year` attribute needed, and no per-flavor `#exclude` override either. `CenCenelec::Identifier#exclude` was deleted for the same reason: the base class now does what it did.

Verified: `spec/pubid/supplement_date_attributes_spec.rb` exercises the mechanism directly; `spec/pubid/bsi/parse_gaps_spec.rb`, `match_primitives_spec.rb` and `adoption_base_spec.rb`, and `spec/pubid/cen_cenelec/relaton_blockers_spec.rb`'s 10 pinned `:supplement_year` cases, all pass unchanged. Because the new logic only fires when `supplement_date_attributes` is non-empty, every other flavor (including ISO/IEC, which deliberately keep a supplement's year in `date` with no protection — see `lib/pubid/cen_cenelec/CLAUDE.md`) is untouched.

**Open question, not resolved here: `#dated_version_of?`/`#draft_of?` on a bare BSI supplement.** Both compare `exclude(:date, :year[, …])`, which — like every other bare `:date`/`:year` exclusion — now protects a supplement's own date unless `:supplement_year` is also passed. Two standalone `BS 7273-4:2015+A1:2021`/`...+A1:2022` objects were `dated_version_of?` each other before this branch (BSI's old `year`-attribute dodge never protected against `exclude(:year)`) and are not after. **Whether that's the right answer is genuinely unclear and deliberately left open pending feedback** — one reading is that this just makes BSI consistent with CEN/CENELEC, which already behaved this way before this branch (its pre-existing per-flavor `#exclude` override had the same protection); the other is that these two generic relational predicates should be widened to accept a `:supplement_year`-aware exclusion set so they can still recognize two differently-dated editions of the *same supplement* as related. (The predicates switched from `matches?(other, ignore: …)` to the equivalent `exclude(…)` comparison so NIST's asymmetric `#matches?` override no longer breaks them; BSI behavior is unchanged.) Locked (as current behavior, not as a verdict) by `spec/pubid/supplement_date_attributes_spec.rb`.

## The `BSI `-prefixed spelling of the BS series parses (pubid#644)

`BSI BS 5950` used to be a hard parse failure: the strip in `Pubid::Bsi::Identifier.parse` (`strip_bsi_prefix`) only dropped the `BSI ` prefix before PAS/PD/DD/BIP (`BSI_PREFIXED_SERIES`), and `BS` was deliberately absent because **BSI never prints `BSI` in front of its own BS series**. That remains true of the **render** — `to_s(with_publisher: true)` still answers `BS 5950` for a British Standard, and the `BSI` prefix is re-added only for `BSI_PREFIXED_SERIES` — but **external references do cite the series as `BSI BS 5950`**, so the prefixed spelling is now accepted on **parse**: `STRIPPABLE_SERIES = BSI_PREFIXED_SERIES + ["BS"]` drives the strip, and the input normalizes to the canonical `BS 5950` (a normalizing parse — never a byte-exact fixture). Two lists, one line apart, because the parse and render halves of the same question legitimately differ: `BSI_PREFIXED_SERIES` answers "which series does BSI *print* its publisher in front of", `STRIPPABLE_SERIES` answers "which series does an *external* citation print it in front of". Locked by `spec/pubid/router_printed_forms_spec.rb` (routing + canonical render + stable reparse).

## pubid-scheme URN (issue #670)

`lib/pubid/bsi/pubid_urn_schema.rb`; rulings in `docs/URN-SCHEMES.adoc`
(`[[urn-bsi]]`). An adopted norm carries the European document along
`base`, so the wrapper shares the slug prefix of the document it wraps
(`BS EN 1073-2:2002` is
`urn:pubid:bsi:cencenelec.en:1073:part-2:year-2002:aen` — qualified
`cencenelec.` token, the document keeps its own schema). `type`, `stage`
and `typed_stage` serialize every registry field, so each field is its own
atom (`typeabbr-`, `stagehs-`, `tsabbr-` …; `typed_stage.abbr` is a list)
— the NIST ruling; reducing them would change `to_hash` and need a
re-crawl.

- **The consolidated bundle states `consolidates` (issue #806)**: `ConsolidatedIdentifier` includes `Components::Relation::ConsolidatedEdge` — one edge toward `identifiers.first` on the additive `relations` wire key; the URN schema carries the `edges-` atom.

## Lane keys: the committee document and the reaffirmation year

- `render_committee_document` printed `00/30300822 DC` without a date; it now
  prints `30300822 DC`. Since pubid-grammar#189 that string parses back
  (`document_number` only, no `year`) and equals `id.exclude(:year)`.
- `AdoptedEuropeanNorm` and `AdoptedInternationalStandard` declare
  `reaffirmation_year` as a reaffirmation attribute. `Pubid::Identifier.reaffirmation_attributes` (default `[]`) names the attributes that hold a reaffirmation year. `exclude(:year)` clears them with the year; `exclude(:date)` keeps them.
- `render_addendum_document` printed two spaces before the addendum number
  (`Addendum No.  1:1976`), in all three lane keys (relaton-api-js#188). It now
  prints one. The 22 addenda of `pass/addendum_document.txt` are byte-exact
  rows after the classification run.

## The bare `NA<n>` token is the AIA designation, not a BSI national annex (pubid#951)

The grammar's `publisher_or_type` alternative admits `NA` as a bare type
token, so `NA0008`, `NA 0008` and the dash-joined `NA0001-NA0006` parsed
into a `NationalAnnex` with **no base** (and `number`/`part` set). That
abbreviated face is not a BSI designation — a BSI national annex is always
`NA to BS …` / `NA to BS EN …`, carrying the standard it annotates in
`base` — it is the AIA metric-series National Aerospace Standard (pubid#936;
`NA0008`, `NA 0132`, `NA0001-NA0006`), the `aia` flavour's `PartStandard`.
Left building, the base-less annex rendered `NA to BS 0008`, which re-parsed
as a DIFFERENT identifier (an annex with base `BS 0008`), so
`parse(render(x)).to_hash != x.to_hash`.

`Identifier.parse` now rejects the shape after the build
(`reject_base_less_national_annex`, the #727 shape ruling — checking the
built object, not a grammar route — and it walks `base` and the
`identifiers` collection, so the wrappers around the same annex reject too:
`NA0008 (all parts)`, `NA 0008 Expert Commentary`, `NA0008+A1:2012`). The
raise is the synthetic `Pubid::Errors::ParseError` shape (`input`, flavor
`"bsi"`, nil `parse_failure_cause`). `Pubid.parse("NA0008")` already routed
to the aia flavour on its exact round trip (the BSI candidate lost on the
render comparison); now the BSI candidate rejects outright before AIA
parses. `NA` stays in `Bsi.prefixes` (`NA to BS …` still routes here), and
those `NA to BS …` forms parse and round-trip unchanged. `from_hash` stays
open (stored-data compatibility): no parse produces the shape and no stored
row carries it. Locked by `spec/pubid/bsi/national_annex_abbreviated_spec.rb`.
**Grammar follow-up (pubid-grammar):** the bare `na` alternative in
`publisher_or_type` is the root cause; removing it (the `na_prefix` rule
already covers every valid NA form) would let the baked grammar refuse
these spellings itself.

## Tranche C pre-parse folds (pubid#912)

`SingleIdentifier.preparse` folds the residual catalogue spellings the baked
grammar does not read onto their canonical grammar forms, each a normalizing
parse with the same hash as the canonical spelling (locked by
`spec/pubid/bsi/tranche_c_spec.rb` and the mirrored `preprocessBsi` folds in
pubid-ts and `preparse` in pubid-rs):

- `BS AU 50:Part 3:Section 1:1977` → `BS AU 50-3-1:1977`
- `CP 327-404/402-50 (1951)` → `CP 327-404, 402-50:1951`
- `BS ISO/IEC 29500 PARTS 1-4:2011` → `BS ISO/IEC 29500-1-4:2011`
- `BS ISO/IEC 9075 1-4, 9-11, 13-14:2011` → `BS ISO/IEC 9075-1-4-9-11-13-14:2011`
- `BS 866 (2R) parts 1 and 2:1940` → `BS 866-(2R)-1 and 2:1940`
- `BS EN 60684-3-116 and 117:2003` → `BS EN 60684-3-116 to 117:2003`
- `BS EN 100114-1/Issue 1:1994` → `BS EN 100114-1/1:1994`
- `BS EN 17988:2024 Series Part 1-6` → `BS EN 17988-1 to 6:2024`
- `PAS 1192-2 Corr 1 (03/13)` → `PAS 1192-2:2013+C1:2013`

The adopted CEN sheet faces (`pubid:cencenelec:sheet-range` and
`pubid:cencenelec:sheet-identifier`) carry their own atoms in the CEN
pubid-scheme URN (`rangesep-`, `rangeend-`, `sheetnum-`; type tokens `srange`
and `sheet`). The `BS EN ISO 8501-1:Supplement:2001` row (adopted base with a
`Supplement` suffix) remains a grammar gap; the 95 PRODUCT rows are catalogue
product/packaging tails belonging to the fetcher's suffix cleanup, and the 8
literal `[...]` rows are truncated catalogue strings.

## Tranche D catalogue forms (pubid-grammar#226)

The remaining BSI catalogue rows of relaton-data-bsi#2 under the owner-approved
policy of pubid-grammar#226 (locked by `spec/pubid/bsi/tranche_d_spec.rb` and
the foreign-flavour twin `spec/pubid/catalogue_tranche_d_spec.rb`):

- **Normalising folds** in `preparse`: `BS ISO/IEC 9945 (Pts 1-4):2003` →
  `BS ISO/IEC 9945-1-4:2003`; `BS EN 50341 Parts 1-3:2001` →
  `BS EN 50341-1-3:2001`; `BS ISO 26000:2010 + IWA 26:2017` →
  `BS ISO 26000:2010 + BS IWA 26:2017`; `BS 2782-1:Methods 120A; 120B
  [...]:1990` → `BS 2782-1:Methods 120A and 120B:1990`; a literal `[...]`
  elision bracket is dropped (`BS A 266; A 267 [...]:1977` → `BS A 266;
  A 267:1977`).
- **Curated enumerated exceptions** (`CATALOGUE_EXCEPTIONS`, exact printed
  ids): the media/form qualifiers (`(CD-ROM)`, `CD ROM Format`, `SET`,
  `& Revised NA`, `v1`/`v2`, `:Supplement:2001`), the parenthesised
  cross-reference, the `ITS MF-` typo, the BS AU bundle's base designation,
  `SET of 188`, the ISO 7799 twin, `ASIS/BSI` → `BS`, and `Advanced Access
  ISO/IEC 20000-1` → `ISO/IEC 20000-1`.
- **`PAS 2030:2012 Edition 2`** is accepted by the grammar's `edition` rule
  (`Edition N`, pubid-grammar#227; renders `PAS 2030:2012 v2`).

Pure catalogue products with no standard designation (`Cyber Essentials`,
`ASME Complete Set:2019`, `BSI Shade gauge`, …) are not designations: the
Pages machine index excludes the curated list in `Relaton::Bsi::INDEX_EXCEPTIONS`
without reporting them as unparseable (relaton gem).

## Tranche E catalogue product forms (pubid#912)

The 78 remaining catalogue product-form rows of the #912 §4.1 classification —
42 parenthesised product/format qualifiers (`(CD-ROM)`, `(Spanish) (Paperback)`,
`(Pack of 10)`, `(AS ISO …)`), 13 trailing `SET` / `- SET` tails and 23
product-form/marketing words (`CD-ROM`, `Version 1`, `Series Kit`, `Handbook`,
`WELSH TRANSLATION`, …) — are curated in `CATALOGUE_EXCEPTIONS` as exact
printed ids mapping to the base designation (the same base the BSI fetcher's
suffix cleanup, relaton-fetch `Build.designator_of`, strips before parsing).
Locked by `spec/pubid/bsi/tranche_e_spec.rb` and the mirrored `preprocessBsi`
table in pubid-ts.

The 3 non-designation merchandise rows of the §4.1 list (`BSI Conversion
Slide`, `BSI ROOT Thesaurus`, `BSI Shade gauge`) have no designation: they
stay unparseable and are excluded from the machine index through
`Relaton::Bsi::INDEX_EXCEPTIONS`. Three more product-form rows
(`BS 5499-11:2002 (AMD 16783)`, `PD ISO 22000:2018 Handbook`,
`PD ISO 45001:2018 Handbook`) are pinned as negatives by pubid-testsuite
(`tests/bsi/_negative.yaml` and `tests/bsi_pfs/_negative.yaml`) and stay out
of the table until a testsuite corpus round graduates them; the fetcher
cleanup strips them at crawl time.

## Catalogue follow-ups: glued EN and bare adopted reaffirmation (pubid#1009, relaton-fetch#62)

- **Glued `EN` (pubid#1009).** `SingleIdentifier.preparse` folds a catalogue
  `BS EN` glued to its number onto the spaced adopted form — both the
  `BS EN1991…` print and the later `BSEN1991…` print
  (`NA+A1:2014 to BS EN1991-1-7:2006+A1:2014` → `NA+A1:2014 to BS EN
  1991-1-7:2006+A1:2014`, a `NationalAnnex` over the consolidated EN;
  `GLUED_EN`). Locked by `spec/pubid/bsi/na_amendment_mapping_spec.rb`.
- **Bare adopted reaffirmation (relaton-fetch#62).** The builder extracts a
  printed `(Rnn)`/`(Rnnnn)` marker before parsing the adopted body; for a
  **bare** adopted identifier (a resold designation with no `BS` prefix,
  `ISO 5963:1985 (R07)`, `ISO 5815-2:2003 (R08) Ed 1`) the marker is now
  applied back to the foreign identifier's own `reaffirmation_year` slot
  (`ISO` declares it), so the render keeps `(R07)` and re-parsing the render
  is idempotent (previously the bare render dropped the marker, which also
  failed the relaton item round-trip). Locked by
  `spec/pubid/bsi/bare_adopted_reaffirmation_spec.rb`.
