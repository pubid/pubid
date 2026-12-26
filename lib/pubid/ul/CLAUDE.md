# UL flavor (pubid#930)

`Pubid::Ul` parses UL's own (bare) designations — the one identifier the
API grammar-miss feed still reported as `no_grammar` after the 12-22/12-23
grammar deploys. The grammar is the baked PARG artifact `data/parg/ul.json`
(source `grammars/ul.parg` in pubid-grammar; version 0.1.0).

## Supported forms

| input | canonical human |
|---|---|
| `UL 62368-1` | `UL 62368-1` |
| `UL 62368-1:2020` | `UL 62368-1:2020` |
| `UL 94` | `UL 94` |
| `UL 746C` | `UL 746C` |
| `UL 486A-486B` | `UL 486A-486B` |
| `UL 60335-2-40` | `UL 60335-2-40` |
| `UL 508A-2020` | `UL 508A-2020` |
| `UL8802` | `UL 8802` |

- `number` keeps the letter suffix and the dash-joined parts UL prints
  (`62368-1`, `746C`, `486A-486B`) — the parts are the designation.
- A 19xx/20xx dash segment is the edition year, not a part: `UL
  508A-2020` reads as `508A` of 2020 (`year`), not part `2020`.
- UL's product URLs glue the mark to the number (`productId=UL8802`), so
  the space after the mark is optional; the renderer prints the canonical
  spaced face.
- `year` is the colon (or dash) date.

## URNs

- Pubid-scheme: `urn:pubid:ul:std:<number>[:year-<Y>]`.
- `to_urn`: `urn:ul:<number>[:<year>]:standard` (pubid-invented; UL has
  no registered namespace).

## Boundary

The ANSI/UL joint designations (`ANSI/UL 4600`, `ANSI/UL 746C`) stay on
`Pubid::Ansi`, which reads the UL mark as a co-publisher; the UL grammar
rejects them. The `relaton-data-ul` dataset is a separate decision
(pubid#930).

## Provenance

Fixtures: `spec/fixtures/ul/identifiers/full/standard.txt` — the
grammar-miss input, the UL catalogue forms, and the grammar test block's
reject forms.
