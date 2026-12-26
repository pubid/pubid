# AAMI flavor (pubid#921)

`Pubid::Aami` parses AAMI designations as the AAMI store and the BSI
storefront print them. The grammar is the baked PARG artifact
`data/parg/aami.json` (source `grammars/aami.parg` in pubid-grammar;
version 0.1.0).

## Supported forms

| input | canonical human |
|---|---|
| `AAMI TIR30:2011 (2016)` | `AAMI TIR30:2011 (2016)` |
| `AAMI TIR24:1999(R)2025` | `AAMI TIR24:1999 (2025)` |
| `AAMI TIR41:2011/(R)2020` | `AAMI TIR41:2011 (2020)` |
| `AAMI/IEC TIR80001-2-7:2014` | `AAMI/IEC TIR80001-2-7:2014` |
| `AAMI/ISO TIR 10974:2018` | `AAMI/ISO TIR10974:2018` |
| `AAMI/ISO/IEC Guide 63:2019` | `AAMI/ISO/IEC Guide63:2019` |
| `AAMI HIT1000-4(PS):2020` | `AAMI HIT1000-4(PS):2020` |
| `AAMI CR510:2021` | `AAMI CR510:2021` |

- The publisher is AAMI; its publishing partners (IEC, ISO) follow the
  mark in `copublishers` (`AAMI/IEC`, `AAMI/ISO`, `AAMI/ISO/IEC`).
- `series` is one of TIR, CR, ST, RT, HIT, NS, EQ, BE, PC, Guide. The
  series is optional on the joint IEC/ISO documents (`AAMI/IEC
  80001-1:2010`).
- `number` keeps the dash-joined parts AAMI prints (`80001-2-7`,
  `TIR124-2`).
- `ps_marker` is `PS` — the printed `(PS)` performance-specification
  mark; the renderer sets the parens.
- `year` is the colon date; `reaffirmation` the reaffirmed edition year,
  in any of the four faces AAMI prints it (a parenthesised year, `(R)`,
  `/(R)`, `R(...)`). The `(R)`/`R` marks are spelling: the year is the
  identity.
- The space between series and number is not captured: the renderer
  prints the canonical glued face (`AAMI/ISO TIR10974:2018`).

## URNs

- Pubid-scheme: `urn:pubid:aami:std:<number>[:series-<S>][:year-<Y>]
  [:reaff-<Y>][:ps-<PS>][:co-<CP>]` (`docs/URN-SCHEMES.adoc`).
- `to_urn`: `urn:aami:<number>:<year>[:series.<S>][:reaff.<Y>][:ps.<PS>]
  [:copub.<cp>]:standard` (pubid-invented; AAMI has no registered
  namespace).

## Provenance

Fixtures: `spec/fixtures/aami/identifiers/full/standard.txt` (the 30
BSI storefront rows pubid#921 reported, the AAMI store's own forms, and
the grammar test block's reject forms). The ANSI/AAMI three-way chain
stays on `Pubid::Ansi` (pubid#918).
