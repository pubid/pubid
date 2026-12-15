# CIE flavor notes

CIE builder attribute assembly.

Read this before you change `lib/pubid/cie/` or `spec/pubid/cie/`. The root
`CLAUDE.md` keeps the cross-flavor contract that every flavor obeys.

- **The builder offered every CIE type the same attribute hash, and the types
  do not share one attribute set.** `Builder#extract_attributes` unconditionally
  set `attributes[:s_prefix]`, but only `Standard`, `DualPublished` and
  `Identical` declare that attribute — `Conference`, `Bundle`, `Proceedings`,
  `Supplement` and `TutorialBundle` do not. lutaml reads only declared
  attribute names out of a constructor hash and reports nothing about the rest,
  so the surplus key was discarded in silence and nothing failed.

  It stopped being silent when `::Pubid::Identifier` began **refusing** an
  unknown constructor key (the cross-flavor contract in the root `CLAUDE.md`):
  **94 CIE identifiers immediately stopped parsing** with
  `ArgumentError: unknown attribute for Pubid::Cie::Identifiers::Conference:
  s_prefix` — every `CIE x005-1992`-style conference paper and every
  comma-list bundle. The fix is one line in `lib/pubid/cie/builder.rb`:
  select the assembled attributes down to those the chosen
  `identifier_class` actually declares, immediately before `new`.

  **The lesson is about where to filter, not about `s_prefix`.** A builder that
  assembles one hash for a family of types must narrow it per type; the
  alternative — letting the constructor drop what it does not recognise — is
  exactly the silence that hid this. `Pubid::Builder::Base#assign_attributes`
  already documents "silently skips unknown attributes" for the same reason,
  but CIE's builder constructs directly and so bypassed it.

  Locked by `spec/pubid/attribute_construction_spec.rb` ("builders offer only
  declared attributes"), which parses a conference paper, a bundle and an
  `s_prefix`-bearing standard, and asserts `Conference` still does **not**
  declare `s_prefix` — so re-adding the attribute to silence the spec would
  turn it red rather than green.

- **All 10 CIE types rendered plain under `to_s(annotated: true)`.** Every
  one composes its own string instead of going through `render`, so none
  reached the shared annotation hook; each now calls
  `annotate_plain_render` on the way out.

  **`Standard` needed more than a wrap.** Its body has three exits — the
  `slash_colon` language form and the legacy bare slash-year form both
  `return` early — and `annotate_plain_render` needs one. The composition
  moved verbatim into a private `render_plain`; `to_s` is two lines. The
  trap is the `private` keyword: written as a **section** it privatises
  every method below it, which swallowed `mr_type` — a public method the
  MR renderer calls. The section goes at the **end** of the class.
  `Bundle` keeps its `return "" unless ids&.any?` guard and wraps only the
  composed value.

  **`Supplement` was a different bug with the same symptom.** It is a
  wrapper: `number` is the supplement ordinal (`"1"`, which does not stand
  alone in `CIE 121-SP1:2009`) and the document's identity — number `121`,
  year `2009` — lives on `base`. Wrapping its `to_s` changed nothing,
  because the annotator only read the wrapper's own attributes. It is fixed
  by `Annotator#emit_tokens` walking `base`, not by anything in CIE.

## pubid-scheme URN (issue #670)

`lib/pubid/cie/pubid_urn_schema.rb`; rulings in `docs/URN-SCHEMES.adoc`
(`[[urn-cie]]`). `s_prefix`/`d_prefix` and `part_separator` are bool/value
facets (spelling only); `style` names how the designation reads and is an
atom; the language format rides `langformat-` and a paren-year
translation's year `transyear-`. A bundle's members are `ids-`; a
supplement's document goes along `base`.

## Corrigendum faces (relaton-data-cie#12)

The grammar reads two attested corrigendum surfaces. The older numbered
record is `CIE 232:2019/Cor1:2020` (`/CorN:year`); the consolidated
correction CIE publishes as `CIE 249:2022-Cor1` (DOI
`10.25039/TR.249.2022.Cor1`) carries no corrigendum year and uses the dash
face. In the grammar the slash face always binds `cor_year` and the dash
face never does, so `Corrigendum#year` alone selects the rendering:
`year ? "/CorN:year" : "-CorN"`. No spelling attribute is stored, the
canonical hash of the dash row has no `year` key, and existing slash rows
keep their hash/URN/render byte for byte. The legacy
`urn:cie:cie…` form is unchanged (it already omits wrappers); the
pubid-scheme URN is `urn:pubid:cie:std:249:year-2022:cor:1` and round-trips.
Locked by `spec/pubid/cie/identifiers/corrigendum_spec.rb`.

## Lane keys: no colon without a year

The `slash_colon` language form printed `/E:` with no year after
`exclude(:year)` (`CIE S 011/E: (ISO 15469:2004(E))`). `Identical#to_s` and
`Standard#render_plain` now print the colon only with a year. The year inside
`iso_reference` is a plain string and stays.

The key `CIE S 011/E (ISO 15469:2004(E))` parses since pubid-grammar#189, and
reads the language as `slash`. `SingleIdentifier#exclude` therefore turns a
`slash_colon` language into `slash` when it drops the year, because
`slash_colon` means "a year follows" and the format is an identity atom.
Without it, `parse(key) != id.exclude(:year)`. `Supplement#to_s` prints the
base language for `slash` as well as `slash_colon`, or the supplement key
`CIE DIS 025-SP1/E` would lose its `/E`.

Known gap: `CIE S 008/E:2001 (ISO 8995-1:2002(E))` keeps `style: legacy` under
`exclude(:year)`, and its key parses back with no style, so `==` fails. The
`exclude` comment records that `style` is deliberately not wildcarded.
