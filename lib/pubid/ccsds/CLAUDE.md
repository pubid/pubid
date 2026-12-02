# CCSDS flavor notes

- **`Cor.1` (no space) is a normalizing parse** (relaton-data-ccsds#18): the baked
  grammar (`data/parg/ccsds.json`, source `grammars/ccsds.parg` in pubid-grammar)
  requires `Cor.` + space + digits. `Parser.normalize_input` (`\bCor\.(?=\d)` →
  `Cor. `) adds the space before the parse, so no artifact was re-baked.
  `CCSDS 231.0-B-4 Cor.1` renders as `CCSDS 231.0-B-4 Cor. 1` and is `==` to the
  spaced parse. Locked by `spec/pubid/ccsds/corrigendum_no_space_spec.rb`.
- **Put an ingestion rewrite in `Parser.normalize_input`, not in
  `data/ccsds/update_codes.yaml`.** `spec/pubid/parg/typed_binding_parity_spec.rb`
  feeds each pass fixture through `Parser.normalize_input` (the pubid#698 seam)
  and then straight to the grammar. It does not apply update codes, so a rule
  there makes the tree path raise on the new fixture.
