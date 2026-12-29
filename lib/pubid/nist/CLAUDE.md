# NIST flavor notes

NIST rendering formats and annotated output.

Read this before you change `lib/pubid/nist/` or `spec/pubid/nist/`. The root
`CLAUDE.md` keeps the cross-flavor contract that every flavor obeys.

- **Six NIST types rendered plain under `to_s(annotated: true)`, and two
  more carried a latent corruption.** NIST's `to_s` takes a **positional**
  `format`, which Ruby fills with a Hash when a caller passes `annotated:`;
  `Identifiers::Base#to_s` already handles that and annotates. The six that
  did not — `CommercialStandardsMonthly`, `CrplReport`, `InteragencyReport`,
  `MiscellaneousPublication`, `Monograph`, `Report` — either compose their
  own string or hand `super` a **Symbol**, which drops the flag. Each now
  pulls `annotated` out of the Hash itself and wraps its result.

  **`Circular` and `Handbook` are the interesting half.** Both did
  `result = super` — which annotates — and then rewrote the edition with a
  **`$`-anchored** regex. Once the string ends in `</span>` the anchor
  cannot match, so the rewrite silently stops applying. Both now strip the
  flag before `super`, rewrite, then annotate.

  **An output assertion cannot catch that**, and this is the lesson: for
  both fixture references (`NBS CIRC 11e2-1915`, `NBS HB 44e2-1955`) the
  annotator matches only the leading publisher, so the tail is bare and the
  wrong order still produces the right string. The spec asserts the
  **ordering** instead — it wraps `annotate_plain_render` and checks the
  string handed to it is already rewritten and carries no span — and that
  assertion was verified to fail when the order is reverted.

  `CircularSupplement` and `SupplementIdentifier` were also normalised:
  both had a date-range branch that returned a hand-composed string without
  ever reaching `super`. `SupplementIdentifier` has four exits, so its
  composition moved into a private `render_plain`; **`super` is not
  reachable from a private method**, so `to_s` hands it in as a block —
  `render_plain(format) { super(format) }`.

- **`all_parts_edition_keys` needed `update`/`update_component`, not
  `edition_year`.** `Identifier.all_parts_edition_keys` defaults to
  `%i[date year edition version]`; NIST's primary edition carrier
  (`edition`, a `Components::Edition`) is already covered, but the Letter
  Circular / Circular "rJun1992"-style revision (`Builder` around the
  "Convert revision with month+year to update component" comment) parses
  into a **separate** attribute, `update`/`update_component`
  (`Components::Update`: number+year+month), which the default list
  missed entirely — `"NBS LC 800 rJun1992"` and `"NBS LC 800 rJul1995"`
  failed to collapse under `#to_all_parts`/`#===`. Fixed with
  `Pubid::Nist::Identifier.all_parts_edition_keys` (`super + %i[update
  update_component]`). **`edition_year` and `revision_year`/
  `revision_month` were investigated and are NOT added**: `Builder` only
  ever sets `edition_year` alongside the real `edition` component (never
  as its sole carrier, e.g. the TechnicalNote "date IS edition" branch),
  and `revision_year`/`revision_month` are transient — converted into
  `update`/`update_component` and cleared to `nil` before the object is
  returned. Neither carries live information `edition`/`update` doesn't
  already cover. Locked by `spec/pubid/all_parts_edition_keys_audit_spec.rb`.

- **The URN parser must rebuild the human face the generator started from,
  field for field.** `UrnGenerator` dot-joins identity fields after the
  number (`urn:nist:sp:304.e2017.A.supp`), and `UrnParser#parse_payload`
  splits them back: the edition/volume/revision glue onto the number, a
  single capital-letter token is a **part** glued to the code
  (`304A`), an edition's additional text keeps its dot (`13e2.June1908` —
  the token after `eN`), `insert`/`errata`/`add` markers glue verbatim,
  the bare `.supp` is supplementability (non-identity) and a valued
  `.supp-<v>` is `sup<v>`. The rebuild is only correct if the flavor's own
  grammar accepts it, so every branch is measured against the corpus —
  before this, the five rows with a part letter, an edition additional
  text, or an addendum marker failed to re-parse and the reference's own
  `parse_urn` raised on its own output. The ts mirror must reproduce
  Ruby's `String#split` behaviour and drop **trailing** empty fields
  (`"800-38.A.supp.add."` splits with a trailing `""` in JS but not in
  Ruby; keeping it appends a stray `.`). Locked by
  `spec/pubid/nist/urn_parser_spec.rb`.

- **FIPS MR keeps the parsed publisher.** `FederalInformationProcessingStandards`
  sets `default_publisher` to `""`, and its `to_mr_style` once started from
  `series_code` alone, so `NIST.FIPS.197-upd1.ipd` rendered `FIPS.197-upd1.ipd`
  — not the DOI suffix NIST publishes. It now mirrors its own
  `to_short_style`: the publisher prefixes only when the input carried one
  (`NIST.`/`NBS.`), and a bare `FIPS 140-3` still renders `FIPS.140-3`.
  Locked by `spec/pubid/nist/identifiers/fips_spec.rb`.

- **pubid-scheme URN (issue #656).** `lib/pubid/nist/pubid_urn_schema.rb`
  covers all 22 types; rulings in `docs/URN-SCHEMES.adoc` (`[[urn-nist]]`).
  `update` and `update_component` serialize every field, so each field is
  its own atom (`upd-`, `updyear-`, `uc-` …); reducing them changes
  `to_hash` and needs a `relaton-data-nist` re-crawl, so it was not done.
  `publisher_was_parsed` (`false` for a bare `FIPS 140-3`),
  `parsed_format`, `edition.original_prefix` and the bracketed
  `translation` are facets. No pass fixture sets `publisher_was_parsed`,
  `supplement.year_end` or the Integer `year`; the review found them by a
  sweep of `full/` and the spec literals, so sweep those too when a schema
  changes. Found in passing, not fixed:
  `NIST.IR.8259Apt` parses as `NIST IR 8259(por)` and loses the `A`.
- **The month+year edition's empty id was the last Law 1b divergence
  (closed 2026-12-11).** `first_number`/`second_number` are the parse's
  BUILD ARTIFACTS — the setter loop stores them and the subset match
  ignores them (`subset_match_spec.rb`'s "ignores the NIST build
  artifacts"), because they are already in `EQUALITY_IGNORED_ATTRS`, so
  `==` never compared them. The one real `==` divergence was the
  caster's historical month+year edition carrying an explicit `id: ""`
  where the from_hash rebuild has nil (NBS CIRC 15-April1909; a first
  attempt also stopped storing the artifacts, which broke the subset
  spec's premise and was reverted). Fixed at the source: the edition
  builds without an id. Measured over all 40,205 full-corpus inputs:
  `to_s` and `to_hash` byte-identical to the pre-fix baseline (0 diffs),
  and the compound faces are `==` after the hash round trip. This closed
  the last NIST entry (`NBS CIRC 15-April1909`) in relaton's
  `nist-structure.txt`; the corpus nightly is fully green. Locked by
  `spec/pubid/nist/compound_intermediate_round_trip_spec.rb`.
- **The from_hash shape residual (part letter suffix and SP subseries)**:
  the parse path builds two shapes the stored rows lost on the way through
  the wire, and the relaton corpus gate's Law 1b
  (parse(render(x)).to_hash == x.to_hash) failed for every affected row
  (run 42204581379, 16–22 NEW nist-structure per slice; the class the
  relaton manifest describes as "the n+UPPER token's structural placement
  differs between the parsed and deserialized forms"). (1) A `part` hash
  without a `type` is the letter suffix — the parse of the printed face
  ("NIST NCSTAR 1A") carries `type: ""`; left nil the component fell back
  to the annex face and rendered "1nA", a different document (the true
  faces are in the relaton-data-nist document records: NIST NCSTAR 1A, NBS
  HR 1-1A). Every type-less part value in the published index is a single
  letter, so the inference is safe. This also repaired the three
  nist-fidelity rows ("NIST SP 1075-NCNnR", "NIST SP 1113-BFRnL",
  "NIST SP 1113-PERMInS"). (2) An SP row's `subseries` is derived metadata
  ("800" from "800-53", Appendix A.2) that parse always recomputes;
  `from_hash` now derives it by the Builder's own condition and rules
  (`derive_subseries_code`, sharing SP_SUBSERIES). Locked by
  `spec/pubid/nist/from_hash_shapes_spec.rb`.

- **The bare compound series is the SERIES REFERENCE (owner ruling on the
  relaton fuzz gate's `NBS CS` mutant).** The compound-series branch of the
  grammar demanded a separator after the series token, so the bare
  abbreviation of a named series failed to parse; the fuzz gate drops the
  edition from a published `NBS CS e15`-style row and kept recording the
  mutant. The ruling: the bare form is a legitimate identity — the v1
  pubid-nist `series.yaml` names CS as Commercial Standards, CSM as
  Commercial Standards Monthly, CIS as Consumer Information Series, CS-E
  as the emergency form — the same partial/bare-reference pattern as
  BIPM's `SI Brochure`. The grammar (pubid-grammar, fleet compiler
  1.3.121) makes the compound branch's separator+tail one optional group,
  so every previously accepted form parses byte-identically and exactly
  the bare compound-series forms join the accept set; simple-series bare
  forms (`CS` alone, no publisher) are deliberately NOT covered. The bare
  forms route through the normal series classes (`NBS CS` →
  CommercialStandard …, `NBS CIS`/`NIST PS`/`NIST DCI` → the base
  `Identifier`), render the short face as the abbreviation and the MR
  face per the v1 series table (`NBS.CS`), and match their series members
  as wildcard queries (`#matches?`). Locked by
  `spec/pubid/nist/bare_series_reference_spec.rb`; the corpus round froze
  the six rows (`NBS CS`, `NBS CSM`, `NBS CIS`, `NBS CS-E`, `NIST PS`,
  `NIST DCI`) into the testsuite with the gem twin in lockstep.

- **"FIPS PUB <number>" is the official RENDER face; the preprocessor
  alias exists so the spellings parse (pubid#697; owner ruling
  2026-11-12).** FIPS is government-published and "PUB" (Federal
  Information Processing Standards PUBlication) is part of the official
  designation, so
  `FederalInformationProcessingStandards#fips_render_lead` renders the
  spelled-NIST-publisher rows as "FIPS PUB <number>" with the tails
  riding the lead; the lead reads `printed_publisher`, so the
  series-default NIST a bare parse fills (#704) is not a printed
  publisher and the bare face stays bare. The grammar reads "NIST FIPS
  <number>", so `normalize_fips_pub_alias!` (head-anchored, immediately
  after the publisher/series stage) folds every printed spelling —
  "FIPS PUB 205" and the publisher-prefixed "NIST FIPS PUB 205"
  (pubid#702) — onto that canonical model, and all the spellings
  converge on one identity: hash-, URN- and MR-identical, and one
  render. The hyphenated numbers and the revision forms the grammar
  models ("FIPS PUB 199 Rev. 1" with its `original_prefix` facet,
  compact "rev1") ride the prefix alias; bare "FIPS <number>"
  (publisher_was_parsed: false), the historical NBS-prefixed rows, and
  the MR face ("NIST.FIPS.197", an identity surface) are untouched.

- **A bare "FIPS <number>" carries the series' NIST publisher (hand-off
  nist-bare-fips-publisher, metanorma-pdfa#114).** relaton keeps a CSRC hit
  only when the parsed citation is `==` to the row, and every row is
  "NIST FIPS …", so a bare "FIPS 197" (publisher nil) answered "Not found".
  The Builder now fills `identifier.class.series_default_publisher`
  ("NIST" on `FederalInformationProcessingStandards`, nil on the base)
  **after** it records `publisher_was_parsed: false`. The flag is
  `equality_ignored`, so the two spellings are `==`; the short and MR faces
  print the publisher only when it was spelled (`printed_publisher`), so the
  bare face still renders `FIPS 197` / `FIPS.197`. The long and abbreviated
  styles now name NIST (before, they began with a stray space). "NBS FIPS"
  keeps its parsed NBS and is not `==` to the bare form. **NBS-era ruling**:
  `#matches?` treats a publisher the query did not spell as a wildcard (and
  no longer compares `publisher_was_parsed`, a spelling), so the query
  "FIPS 46" still finds "NBS FIPS 46" — before this, a bare query matched
  neither the NIST nor the NBS row. `===` needs the same rule
  (`subset_skipped_attributes`), because the filled publisher is no longer
  the nil the subset match read as "anything"; **the two primitives must
  agree, so change them together.** `to_hash` of a bare parse gains
  `publisher: NIST`; the 21,365-id `full/` corpus has no bare FIPS row, so
  no fixture output moved. `from_hash` fills the default by the same rule
  (`apply_series_default_publisher`, shared with the Builder), so a row
  stored before this change (`publisher_was_parsed: false`, no publisher)
  is still `==` to the parse. Not covered: `new(series:, number:)` fills
  nothing (its flag defaults to true, so it means a spelled form anyway).
  Locked by
  `spec/pubid/nist/bare_fips_publisher_spec.rb`.

- **The default-series plain-number branch (pubid#711).** A citation
  shaped like the docnumber — "800-90B", the docid-derived citation face
  of NIST.SP.800-90B — and its publisher-led spelling "NIST 800-90B"
  carry NO series token, and the grammar's series alternatives never
  reached them: every branch demanded a series token (or, after a bare
  publisher, only the dated ISO-date digits). The grammar (nist.parg,
  fleet compiler 1.3.126) gained two trailing `identifier` alternatives
  that ride the SAME report-number tail as the series-bearing branches —
  `(publisher) (space) (report_number) …` and bare `(report_number) …` —
  placed LAST so PEG ordering leaves every previously accepted form on
  its original alternative (they only catch inputs that previously
  failed outright). The identity defaults onto the SP series: the Router
  dispatches `SpecialPublication` when the parse carries no series and
  no dated date, and the Builder fills `series` from the new
  `Identifier.default_series` class method (SP is the default — the
  docid of the real document is NIST.SP.800-90B). The publisher rides
  the #704 machinery: `SpecialPublication.series_default_publisher` is
  now "NIST", so the bare parse fills the publisher after
  `publisher_was_parsed: false` and is `==` to the spelled form (URN-,
  MR- and hash-equal but for that equality-ignored flag; the MR face is
  the exact "NIST.SP.800-90B" DOI surface relaton-data-nist stores).
  The SHORT face keeps the bare spelling (publisher suppressed);
  the MR face always carries the publisher (`to_mr_style` prints
  `(publisher || "NIST")`), so the bare parse lands on the DOI-style
  face directly. The dated alternative keeps priority
  ("NIST 2023-04-15 001" stays `DatedDocument`), and the routing probe
  ("zzqx-nonsense-9714") still fails, so NIST is not disqualified as a
  `Pubid.parse` fallback. `to_hash` of the two bare-series probes
  ("SP 123", "SP 800-90B") gained `publisher: NIST` — the #704 ruling
  generalized to the SP series; no corpus row moved. Locked by
  `spec/pubid/nist/default_series_plain_number_spec.rb`; the corpus
  round froze the four faces (the two publisher-led spellings as
  non-normalized aliases of the canonical cases, the two bare ones as
  canonical `publisher_was_parsed: false` cases) with the gem twin in
  lockstep.

- **A dotted tail after a bare number reads the same in every prefix form
  (relaton-data-nist#37).** The relaton NIST crawler spaces only the DOI's
  `PUB.SERIES.` prefix, so it parses a **mixed** spelling: `NIST SP 1271.ukr`.
  `normalize_mr_translation_codes!` turned the final `.xxx` into ` xxx` only for
  the all-dots form with a pure-digit number, so the mixed form (and
  `NIST.IR.8259B.spa`, a letter-suffixed number) reached the grammar with the
  dot, which reads `.u` as a part letter and `kr` as a two-letter translation:
  `NIST SP 1271-u(kr)` — a face the gem then could not parse, so 14 published
  ids were dropped from the index. A second rule now accepts a dot or a space
  after the publisher and after the series, and an optional capital letter
  after the number — but **only for a known language tail**
  (`Preprocessor::TRANSLATION_TAIL_CODES`: the codes in relaton-data-nist plus
  the `Caster::TRANSLATION_MAP` keys). **Do not widen it to any lowercase
  tail.** A first version did, and review found that spacing a marker gives it
  a wrong meaning: `NBS CIRC 154.sup` silently lost its supplement, and
  `NIST SP 1262.rev` became revision `ev`. The all-dots MR rule keeps its old
  any-tail behaviour unchanged. Marker tails in the mixed form are still
  corrupted (`NIST FIPS 197.ipd` → `197-i(pd)`, `NBS TN 467.add` →
  `467-a(dd)`); they are not in #37, and they need their own per-marker
  ruling. A hyphenated number (`800-181.spa`) never needed it. Verified byte-identical
  over the 21,382-id `full/` corpus. Two ids are a crawler bug (`…;https://…`,
  hand-off `relaton__relaton__nist-doi-semicolon-split`). Locked by
  `spec/pubid/nist/dotted_translation_spec.rb`, which also pins that rejection.

- **`NIST NWIRP GCR` and `NBS RPT SA150` (the grammar half of #37).** The
  vendored `data/parg/nist.json` comes from pubid-grammar PR #170. It adds the
  compound series `NIST NWIRP GCR` / `NIST.NWIRP.GCR` and a letter-prefixed
  number on the `RPT` path only. The RPT forms needed no gem change. The GCR
  sub-series needed two: the grammar captures the MR spelling as one token
  `NIST.NWIRP.GCR`, so `Caster::DOTTED_COMPOUND_SERIES` folds it onto the
  spaced token before the publisher split (else the publisher is nil and the
  MR face is `NIST.NIST.NWIRP.GCR.1-2`); and the series value keeps its space
  (`NWIRP GCR`), so `Identifiers::Base::MR_SERIES_FACES` prints it dotted in
  the MR face. `to_mr_style` does **not** read the `mr` table of
  `data/nist/series.yaml`; wiring that table in would move many MR faces
  (`MONO` → `MN`), so the map stays narrow. Other spaced series (`CSRC Book`,
  `ITL Bulletin`) still print a space in the MR face; that is older and not
  in #37. The official `to_urn` prints the series raw
  (`urn:nist:nwirp gcr:1-2.supp`); it parses back, and the pass corpus
  already has 114 `Rev. N` URNs with a space, so it was left. The pubid-scheme
  URN escapes the space (`series-NWIRP~20GCR`). Locked by
  `spec/pubid/nist/nwirp_gcr_rpt_letter_number_spec.rb`.
  The classification run for these fixtures dropped seven inputs that lived
  only in `pass/` (the bare series references `NBS CS` … and
  `NIST FIPS 199 Rev. 1`); they are now in `full/complete.txt`.

- **A handbook number with a dash keeps its prefix (`HB 105-1e2019`).**
  `Preprocessor#revert_handbook_edition!` turns `HB 130e1979` into
  `HB 130-1979` before the grammar runs. Its old pattern,
  `[^:\s.]*?(\d+)e(\d{4})`, did not capture the lazy prefix, so it ate
  `105-` and kept `1`. `HB 105-1e2019` and `HB 150-1e2019` both became
  `NIST HB 1e2019` with one hash, and relaton-index kept one row for two
  handbooks. A later rule in `normalize_legacy_corpus_spellings!` copied
  that loss into the all-dash form (`HB 105-1-2019`) "for consistency"; it
  is deleted. The pattern now captures digits and dashes only,
  `(\d[\d-]*)e(\d{4})`. **Keep the class to digits and dashes**: with any
  prefix, `HB 146v1-1991` lost its year (`NIST HB 146v1`), because the grammar
  reads no dash year after a volume. With the digit class it stays
  `146v1e1991`, the same as the MR form. Over the 21,383-id `full/` corpus,
  28 ids changed and all are repairs; the distinct hashes rose by one.
  Out of scope: `data/nist/update_codes.yaml` maps
  `NIST.hb.150-1-2017` to `NIST.HB.105-1r2017`, a 150 handbook to 105.
  Locked by `spec/pubid/nist/identifiers/handbook_spec.rb`.

- **A dash (historical) edition with an update renders AFTER the update
  (pubid#954).** `edition_historical` is a single-digit `-N` suffix
  (`NIST SP 800-63A-4`). Glued to the number it reads back as part of the
  report number (`NBS TN 7C-1` is the number `7C-1`), so
  `Nist.parse("NBS TN 7C/Upd89-1")` (number 7, part C, edition `-1`,
  update 89) used to render `NBS TN 7C-1/Upd89`, whose re-parse lost the
  part and edition — a render/parse closure break found by the pubid-rs
  `mutation_never_panics` property. The grammar reads the `-N` after the
  update instead, so `append_short_components` defers the dash edition
  past `update_component` (`deferred_dash_edition?`);
  `NBS TN 7C/Upd89-1` is the canonical face and a fixed point. Only
  dash editions without `additional_text` and with an update defer —
  `NIST SP 800-63A-4` (part letter separates), `NIST SP 800-53r4/Upd3-2015`
  (revision) and `NBS CIRC 15-April1909/Upd1` (month-year) are unchanged.
  Locked by `spec/pubid/nist/tn_dash_edition_update_closure_spec.rb`.
