# IDF flavor notes

## The stage iteration reaches the model (pubid#827)

- The typed bindings capture the iteration digit on its own
  (`stage_iteration`: `123.2`, or the digit of `CD2 123`), but the builder
  cast had no arm for the key and raised `Unknown type: stage_iteration`.
  The cast now builds a `Components::Iteration` (the attribute is the one
  `::Pubid::Identifier` declares; ISO's builder casts the same key).
- Every surface renders the iteration after the number (`.2`), on the base
  document and on a supplement (`…/AMD 1.2:2023`): the renderer's
  supplement branch used to drop both the iteration and the language tail
  the grammar accepts there.
- `IDF CD2 123:2010` normalizes to `IDF/CD 123.2:2010`.

## The supplement URN is its base's URN plus the layer (pubid#827)

- `IDF 146:2003/AMD 1:2023` -> `urn:idf:146:2003:amd:1:2023`. The generator
  used to build from the supplement's own ordinal and year
  (`urn:idf:1:2023:amd:amd:1`), so `IDF 150:1990/AMD 1:2023` shared one URN
  with it.
- `UrnParser` inverts every face again (it used to read two segments): the
  typed-stage token, the `-part`/`-subpart` segments, `iter-N`, the
  languages, and the supplement layer. The stage lookup runs before the
  language check — a two-letter stage (`cd`) would read as a language code.
- A URN carries no spaces: the type token is `awirm` for `AWI RM`.
- The all-parts wrapper keeps the document URN by an earlier decision ("GB
  and IDF mark no series in the URN"); it is the one pass id that reshapes
  through `Pubid.parse(to_urn)`.

## The pubid-scheme atoms of the unfixtured surfaces (pubid#827)

- `subpart`, `lang` (`languages.*.code`), `iter` (`stage_iteration`) and
  `ids` (`identifiers`, the all-parts wrapper) are declared. Before them a
  subpart, a language, a stage iteration or the all-parts wrapper raised in
  `to_pubid_urn` — a schema gap is loud by design, and nothing exercised
  those surfaces.

## The fixtures carry their rejection net (pubid#827)

- `spec/fixtures/idf/identifiers/full/` is the input set;
  `rake "validation:classify[idf]"` rebuilds `pass/` and `fail/` from it.
  `full/idf-rejects.txt` holds the inputs the grammar refuses, so every
  run re-derives the fail rows.
- `spec/pubid/idf/fixtures_spec.rb` is the net: pass rows parse and render
  as recorded, fail rows stay rejected, and the distinct `full/` inputs are
  conserved. The classifier dedupes raw lines, and one input can sit in two
  `full/` files under two line shapes, so conservation compares distinct
  inputs.
- Known, left alone: `from_hash(to_hash) == parse` is still pending for
  IDF (`Type`/`Stage` `abbr` is `""`, dropped by `to_hash`, restored as
  nil) — see `PENDING_EQUALITY` in `spec/pubid/identifier_roundtrip_spec.rb`.
