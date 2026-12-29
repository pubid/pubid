# AIA flavor (pubid#936)

`Pubid::Aia` parses AIA (Aerospace Industries Association) designations —
the National Aerospace Standards (NAS) program and the AIA publications —
as aia-aerospace.org and the monthly NAS/NASM mailing memoranda print
them. The grammar is the baked PARG artifact `data/parg/aia.json` (source
`grammars/aia.parg` in pubid-grammar; version 0.1.0).

## Supported forms

| input | canonical human |
|---|---|
| `NAS 1149` / `NAS488` | same |
| `NAS 1149 Rev 3` | same |
| `NAS9300-003` | same |
| `NAS1121-NAS1128` | same |
| `NASM 24665` / `NASM21143/2` | same |
| `NAM 1113` | same |
| `NA0132` / `NA 0132` | same |
| `MS 24665` / `MS 24665RevA` / `MS 24665 Rev A` | same |
| `SGC-1` / `AIA-07500-001` | same |
| `AIA R-017` | same |
| `AIA/NAS 979` | same |

- The series token (`NAS`, `NASM`, `NAM`, `NA`, `MS`) is required — a
  bare acronym never parses here. `NA` is shared with BSI's national
  annex (`NA to BS EN …`); the AIA grammar rejects it without a number,
  and the BSI parser rejects the bare `NA<n>` face as well (pubid#951), so
  the abbreviated token is AIA's alone.
- Optional dash number (`NAS9300-003`), style (`NASM21143/2`), range
  (`NAS1121-NAS1128`) and revision (`Rev 3`, `RevA`, `Rev A`).
- The joint face `AIA/NAS 979` lands the `AIA` token in `copublishers`.

## Identity and serialization

Four leaf types: `Identifiers::PartStandard` (`pubid:aia:part-standard`),
`MilitaryStandard` (`ms`), `Report` (`report`) and `Specification`
(`spec`). `publisher` defaults to `Components::Publisher(body: "AIA")`.
`number` is the index key. Identity atoms: `series`, `dash_number`,
`style`, `range_end`, `revision`, `report_series`. Spelling facets
(`equality_ignored`): `series_separator`, `revision_marker`.

## Routing

- `Pubid::Aia.prefixes` = `AIA`, `NAS`, `NASM`, `NAM`, `NA`, `MS`, `SGC`.
  `NAS 1149` and `MS 24665` route here (the GB grammar's acronym-shaped
  publisher code no longer claims them).
- The bare `NA` metric series (`NA0008`, `NA 0008`, `NA0001-NA0006`) is
  AIA's: `Pubid.parse` routes it here, and since pubid#951 the `bsi`
  parser rejects the base-less `NationalAnnex` shape its grammar used to
  build from the same token (a BSI national annex is always `NA to BS …`).
- The S-Series IPS codes the AIA site also lists (`S1000D` … `SX000i`)
  stay on the `asd_stan` flavor — one designation, one flavor.

## URNs

- `to_urn`: `urn:aia:<part|ms|report|spec>:<number>[:series.X][:dash.N][:rev.A][:range.X][:rseries.R][:copub.AIA]`.
- `to_pubid_urn`: schema `pubid_urn_schema.rb` (documented in `urn.adoc`).

## Fixtures

`spec/fixtures/aia/identifiers/full/*.txt` (274 designations: the
NAS/NASM mailing harvest + the grammar's attested faces; classified to
`pass/` by `rake "validation:classify[aia]"`).
