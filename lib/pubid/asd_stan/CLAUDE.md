# ASD-STAN flavor (pubid#935)

`Pubid::AsdStan` parses ASD-STAN designations — the standards body of the
Aerospace, Security and Defence Industries Association of Europe — as the
ASD-STAN catalogue (api.stan-shop.org) and the asd-europe.org pages print
them. The grammar is the baked PARG artifact `data/parg/asd_stan.json`
(source `grammars/asd_stan.parg` in pubid-grammar; version 0.1.0).

## Supported forms

| input | canonical human |
|---|---|
| `ASD-STAN prEN 4650 P3` | same |
| `ASD-STAN prEN 6128 P3 - Corrigendum` | same |
| `ASD-STAN prEN 3014 P4-Corrigendum 1` | same |
| `ASD-STAN EN 9100:2018` | same |
| `ASD-STAN TR 9255 P2` | same |
| `S1000D` / `S1000D Issue 7` / `S2000M 3.1` | same |
| `ASD-STAN S 1000D` | same |
| `ASD-STE100` / `ASD-STE100 Issue 8` / `ASD-STE100-Issue 8` | same |
| `SM-0001 Issue C` / `SM-0001.01` | same |

- The European family (prEN / EN / TR) carries a `number`
  (optional dash part), an optional year (`date_separator` `:` or `-`), a
  provisional edition (`P<n>`, `provisional_edition`) and a corrigendum
  (`corrigendum` marker, optional `corrigendum_number`).
- The S-Series IPS codes carry `spec_letter` (the trailing discipline
  letter) and an optional issue (`issue`, `issue_marker` `Issue`).
- `ASD-STE100` and the SMS `SM-0001` series carry `number` + optional
  `supplement` + `issue`.
- The catalogue's `DIN EN …:…` rows are the DIN adoption print and its
  `AS/AGS …` rows are SAE resale — neither is an ASD-STAN designation and
  neither parses here.

## Identity and serialization

Six leaf types: `Identifiers::ProposedEuropeanStandard` (`pubid:asdstan:proposed-european-standard`),
`EuropeanStandard`, `TechnicalReport`, `IpsSpecification`,
`SimplifiedTechnicalEnglish`, `SafetyManagementStandard`. `publisher`
defaults to `Components::Publisher(body: "ASD-STAN")`. `number` is the
index key. Identity atoms: `year`, `provisional_edition`, `corrigendum`,
`corrigendum_number`, `spec_letter`, `issue`, `supplement`. Spelling
facets (`equality_ignored`): `date_separator`, `corrigendum_separator`,
`issue_marker`, `issue_separator`, `publisher_prefix`, `code_separator`.

## Routing

- `Pubid::AsdStan.prefixes` = `ASD-STAN`, `ASD-STE100`, `SM-0001`, and
  the S-Series member codes (`S1000D`, `S2000M`, `S3000L`, `S4000P`,
  `S5000F`, `S6000T`, `SX000i`, `SX001G`, `SX005G`); never a bare `S`.
- Registered under `:asd_stan` and the alias `:"asd-stan"` — the official
  URN namespace `urn:asd-stan:` routes through that alias.
- The AIA flavor rejects the S-Series codes (`pubid#936`): one
  designation, one flavor.

## URNs

- `to_urn`: `urn:asd-stan:<pren|en|tr|ips|ste|sms>:<number>[:p.N|:letter.D|:issue.X|:cor…]`.
- `to_pubid_urn`: schema `pubid_urn_schema.rb` (documented in `urn.adoc`).

## Fixtures

`spec/fixtures/asd_stan/identifiers/full/*.txt` (142 designations: the
catalogue harvest + the grammar's attested faces; classified to `pass/`
by `rake "validation:classify[asd_stan]"`).
