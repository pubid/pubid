# SAE flavor notes

## Source of the codes: SAE's Crossref deposits

relaton indexes every SAE standard from Crossref (prefix `10.4271`, type
`standard`). The DOI suffix is SAE's own edition code, lower-case and without
hyphens: `10.4271/j3016_202104` is `SAE J3016_202104`, `10.4271/amsqqa250_4b`
is `SAE AMS-QQ-A-250/4B`. relaton upper-cases the suffix and prefixes `SAE `,
so pubid must read the hyphen-free spelling as well as the printed one.

Measured on the full deposit list (2026-11-04, 47,692 DOIs): **46,726
parse**, and every parsed code round-trips through `to_s`, `from_hash` and
the URN, with **0 `to_hash` collisions**. The 966 that do not parse are:

- **791 CP\*** (`CPGM`, `CPFD`, `CPKW`, …): SAE "Certified Power" data
  products — engine power/torque data certified under SAE J1349, one per
  vehicle and level (`CPGM2_15LFXCOCA`: "J1349 Certified Power Engine Data
  for GM as used in 2015 LFX Colorado/Canyon - Level 2"). The letters after
  `CP` name the manufacturer (`GM`, `FD` Ford, `FC` FCA, …). **Since
  pubid-grammar#187 (the index-gap wave) the underscored codes parse** —
  the tracker's 658-row CP bucket (relaton-data-sae#5) is the whole point
  of the widening. The manufacturer families are open-ended (`CP` plus any
  two letters), so they hold no `TYPES` row: the builder stores the
  captured spelling and the glued separator. A code without its underscored
  programme code is still no identifier: `SAE CPGM2016` — the synthetic
  DOI of relaton's "reports a record pubid cannot parse" spec
  (`spec/sae/relaton/sae/data_fetcher_spec.rb`), which, with
  `bibliography_spec.rb` and `docs/sae.md`, relies on it failing to parse —
  still rejects, pinned by `spec/pubid/sae/crossref_coverage_spec.rb`.
- **175 one-offs**, none more than 32 of a kind: language tails
  (`IA9137_DEDE`), `J2534-2/10_5_00`, `_4Q2012`, type-less `SAE6857`,
  `_MMYYYY` dates (`CS1939_042012`, `J2012DA_012013` — the builder's
  month check refuses the J ones, which would otherwise read as year 120,
  month 13), `ISO/SAE21434`, `IEEE/EIA12207`, and ~30 families of 1–8
  documents whose printed form is unknown (`HEB`, `EQB`, `TAHB`, …). The
  `SUP1` supplements, the `AMSLP`/`AMSHHG` families and the other
  supplemental shapes moved out of this bucket in pubid-grammar#187 — see
  the model section below. Add a family by adding it to
  `Components::Type::TYPES` and re-baking the grammar (below).

## Model

| attribute | example | `===` |
|---|---|---|
| `type.abbr` (printed form) | `AMS`, `AMS-QQ-A`, `GEIA-STD` | stated |
| `number` | `4121`, `0001`, `1939DA`, `174M`, `1939-71` | stated |
| `part` | `2` of `J2337/2`, `H1025` of `AMS5622/H1025` | strict |
| `revision` | `J` of `AMS4121J`, `6` of `USCAR2-6` | wildcard |
| `amendment` | `1` of `AS5259/7A_A1` | strict |
| `date` (`year`, `month`) | `J3016_202104` | month is a wildcard |

The grammar only segments the code; `builder.rb` decides what each segment
means, because the meaning depends on the family:

- **A one-letter tail is the revision** (`AMS4121J`, `AS22520/45A`), so every
  revision of a document shares one `number` bucket and `SAE AMS4121 ===`
  each of them. relaton then picks the highest revision.
- **Except the `M` of a J or JA report**, which marks the metric document
  (`J174M`) and stays in `number`. AMS revisions do reach `M` (`AMS2400M`),
  so the exception is per family (`Type::METRIC_SUFFIX`).
- **A longer tail is another document** (`J1939DA` digital annex,
  `J2735SET`) and stays in `number`, in its own bucket.
- **A dash number is part of `number`** (`J1939-71`, `EIA649-2`; the DOI
  writes some of them `_1`: `EIA649_1A` → `EIA-649-1A`). For USCAR the dash
  is the revision (`USCAR2-6` is USCAR-2 Revision 6, `Type::DASH_REVISION`).
- **`part` and `amendment` are `subset_strict`**: `SAE J2337` does not match
  `SAE J2337/2`, and `SAE AS5259/7A` does not match `SAE AS5259/7A_A1`.

Since pubid-grammar#187 (the index-gap wave, relaton-data-sae#5) the
grammar also reads the supplemental, appendix and programme-code
designations. They have no dedicated model slot, so the builder folds them
into the designation the printed code carries — every variant document
keeps its own bucket and the render is a fixed point:

- **A supplement keyed on its parent** (`AS1339SUP1A`): `SUP<n>` folds into
  `number` (own bucket, the way the `J1939DA` tail does), the supplement's
  letter is the `revision`, so `SAE AS1946SUP1 ===` every revision of the
  supplement and the parent `SAE AS1946` matches none of them.
- **An appendix of the parent** (`AS9000-APPNDX1A`): folds into `number`
  like a supplement.
- **An AMS material part** (`AMS03_28PT1A`): `_<material>PT<part>` folds
  into `number` (`03_28PT1`), the letter is the `revision`. Bucketed per
  material part.
- **A section of a slash part** (`ARP4102/5SECT1`): the section folds into
  `part` (`5SECT1`) — the grammar's part rule reads `SECT` back, so the
  render round-trips.
- **A certified-power programme code** (`CPGM1_07LH6_LC9`): the underscored
  code folds into `number`, one bucket per certified product.
- **A non-date underscore mark** (`_ASCII`, `_PTBR`, `_CKLST`, `_DA`,
  `_APXA`, `_PL_009`): printed AFTER the revision letter, where the
  designation's own print order (number /part revision `_A` amendment)
  cannot reach, so the whole printed designation folds into `number`
  (`6500A_CKLST`) and no revision/part/amendment slot is set.
- **A lettered legacy family** (`AE4L-78`, `AMSHHG101A`, `ANSIB92.2M`,
  `ARIC758-2`, `B-92.1/96`): outside `TYPES` (their number shape differs —
  `legacy_number` carries a decimal), it keeps its captured spelling;
  `Type::LEGACY_TYPES` holds the separator (`B`/`AE4L` print their series
  hyphen, the rest glue), and `type_table_spec.rb` pins the grammar's
  `legacy_type` alternatives against it.

Rendering follows SAE: no space after the type (`SAE J3016`, the old
`SAE J 3016` still parses), a hyphen after a family that kept a military or
industry series hyphen (`Type::TYPES` holds the separator, `LEGACY_TYPES`
the legacy ones), `_YYYYMM` when
the month is known and `:YYYY` otherwise. The amendment tail `_A1` has no
known printed form and keeps the DOI's.

## The residual forms of pubid#941: pre-parse normalization

The baked 0.3.0 grammar does not segment three designation shapes the
MOBILUS harvest / BSI storefront print; the pre-parse
(`Pubid::Sae::Identifier.preparse`) rewrites each to the canonical
spelling the grammar does read, so the identity is unchanged and `to_s`
renders the canonical form:

- **The glued numeric series** (`SAE1007A`, MOBILUS product codes) and the
  storefront's spaced `SAE 1007A:2024`: the number carries no family
  token, so the "SAE" family token is inserted — `SAE SAE1007A`, the
  wave-4 `SAE SAE1001` row and relaton-data-sae's primary docidentifier.
- **The AS Amendment Record tail** (`AS12810AR-6`): the AR suffix prints
  *before* the dash number, where the grammar's capture order (number,
  dash, tail) cannot reach. The pre-parse swaps the two segments
  (`AS12810-6AR`) and the builder puts the printed order back into
  `number` (`12810AR-6`, printed verbatim), gated on family AS + tail
  `AR` + dash so no other dash+tail shape moves.
- **The glued ANSI Z26.1 joint spelling** (`SAEJ3097/ANSIZ26.1_202604`):
  SAE's own product code for the J3097 / ANSI Z26.1 standard, whose
  canonical code is `J3097Z26_202604` (both sit in MOBILUS's `codes[]`).
- **The welded publisher mark** of the storefront's alternate designators
  (`SAEJ1349_202511:2025`, `SAEAS 1007M:2022`, `SAEAMS C27725E:2025`):
  the grammar requires the space after the `SAE` mark.

The BSI storefront's publication-year twin after the stabilised date
(`SAE J1349_202511:2025`) is read by the 0.3.0 grammar
(`publication_year`); the builder refuses a pair that disagrees and keeps
the agreed year once. The twin is **not** kept on render (pinned by
`spec/pubid/catalogue_wave1_spec.rb` and the `!input!rendered` rows of
`spec/fixtures/sae/identifiers/pass/sae.txt`), so the round trip is
`parse("SAE J1349_202511:2025").to_s == "SAE J1349_202511"`; the
designation forms of pubid#941 are pinned by
`spec/pubid/sae/residual_941_spec.rb`.

## The grammar is baked here from a hand-off source

`data/parg/sae.json` was compiled with the pinned parsanol from the source
recorded in hand-off `pubid__pubid-grammar__sae-crossref-coverage` (the same
text sits in the artifact's `source` field). Until pubid-grammar lands it,
`pubid-grammar/grammars/sae.parg` is the OLD grammar, so `parsanol parg
check` against it reports stale. To change the grammar, extract the source
(`jq -r .source data/parg/sae.json`), edit, and re-bake:

```bash
bundle exec parsanol parg compile sae.parg -o data/parg/sae.json
bundle exec parsanol parg test data/parg/sae.json
```

The `doc_type` alternatives are the `Type::TYPES` keys plus their
hyphen-free spellings, longest first (PEG commits to the first match, so
`AMS` comes after every `AMS…`). `spec/pubid/sae/type_table_spec.rb` fails
when the two lists drift or an alternative shadows a longer one.
