# NEMA flavor (pubid#863)

`Pubid::Nema` parses NEMA designations as the NEMA Standards Store and the
ANSI co-publisher fixtures print them. The grammar is the baked PARG
artifact `data/parg/nema.json` (source `grammars/nema.parg` in
pubid-grammar; version 0.1.0).

## Supported forms

| input | canonical human |
|---|---|
| `NEMA MG 10070-2026` | `NEMA MG 10070-2026` |
| `ANSI NEMA MW 01000-2025` | `ANSI/NEMA MW 01000-2025` |
| `ANSI/NEMA C78.377-2017 (R2024)` | `ANSI/NEMA C78.377-2017 (R2024)` |
| `ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020)` | same |
| `NEMA 250-2014` | `NEMA 250-2014` |

- Optional co-publisher chain ending in NEMA: `ANSI NEMA` (the store's
  space form), `ANSI/NEMA` (the joint prefix), `ANSI/ASHRAE/NEMA` (the
  printed chain). The chain tokens land in `copublishers` (in printed
  order, `Components::Publisher`), the publisher is the NEMA default.
- Optional series: `MG`, `MW` (space-joined) or the dotted `C78`.
  `series_separator` is a spelling facet (default ` `).
- Optional `Standard` keyword (`standard_keyword`, a spelling facet).
- Edition year after `-` (or `:`, `date_separator` facet; default `-`).
- Reaffirmation/supersession mark `(RYYYY)` / `(RAYYYY)` / `(SYYYY)` in
  `affirmation_kind` / `affirmation_year` (identity, the ANSI names).

## Identity and serialization

`_type: pubid:nema:standard` (the only leaf, `Identifiers::Standard`).
`publisher` defaults to `Components::Publisher(body: "NEMA")` and is
dropped from `to_hash` at its default; `date_separator` (`-`),
`series_separator` (` `) and `standard_keyword` (nil) are dropped when at
their defaults. `to_hash` carries `copublishers` as
`[{"body" => "ANSI"}, …]` like the ANSI flavor.

## Routing

- `Pubid::Nema.prefixes` = `["NEMA", "ANSI NEMA"]`; the joint prefix
  `ANSI/NEMA` comes from `schema/core/joint_prefixes.yaml` (shared with
  `Pubid::Ansi`, symmetry like ANSI/AMCA and ANSI/ASHRAE).
- `Pubid.parse("ANSI/NEMA …")` routes to NEMA (non-umbrella owner first);
  `Pubid::Ansi.parse` still parses the form through its generic
  copublisher grammar (its testsuite corpus row stays).
- `Pubid.parse("ANSI/ASHRAE/NEMA Standard 201-2016 (RA2020)")` stays on
  the ASHRAE flavor: ANSI is the umbrella prefix owner and returns the
  ASHRAE fallback before the non-owner NEMA candidate is tried. ASHRAE's
  corpus row (`copublisher: ANSI/ASHRAE/NEMA`) is untouched.

## URNs

- `to_urn` (pubid-invented, no NEMA namespace):
  `urn:nema:<number>:<year>[:series.X][:affirm.KYYYY][:copub.a-b][:stdword][:standard]`.
- `to_pubid_urn`: schema `pubid_urn_schema.rb` (documented in `urn.adoc`).

## Slugs

`mr_type` is `standard`; `mr_publisher` joins the co-publisher chain
(`ansi-nema`); `mr_number_with_part` carries the series and the
affirmation mark (`mg-10070-r2024`), so distinct series/marks never share
a filename. `mr_year` reads the plain `year` string.

## Fixtures

`spec/fixtures/nema/identifiers/full/standard.txt` (classified to
`pass/standard.txt` by `rake "validation:classify[nema]"`).
