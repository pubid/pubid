# Your identifiers, implemented

The PubID offer to a standards development organization (SDO). Audience: a
secretariat or committee that owns a published identifier scheme and the
infrastructure around it.

Issue pubid/pubid#807, part of the SOTA 2027 phase-2 program (umbrella
pubid#809). This document is groundwork — documents and analysis only; the
outreach is the owner's.

## The scope ruling (recorded verbatim, owner 2026-11-29)

> IHO adopted its own MRN namespace — we **implement their published patterns
> for them** (IHO MRN per the S-100WG4 guidance at iho.int). The offer must
> NEVER claim SDO namespaces, adoptions, or patterns as ours. Our identity:
> "your published identifiers, implemented — with grammars, corpora, and
> tooling you can adopt as your own."

Everything below is written under that ruling. Where this document names a
body's namespace or scheme, the namespace and the pattern are the body's own
published work; PubID is the implementation layer.

## The offer

A standards body publishes an identifier scheme as prose rules and examples.
Software consuming those identifiers — catalogues, bibliographic indexes,
document pipelines, LLM tooling — re-derives the rules by hand, per
implementation, and the implementations drift. PubID offers the missing
middle layer:

1. **A declarative grammar of your published scheme.** Your identifier rules
   become a PFS definition (edition 2 — the PubID Format Schema: human-readable
   parse rules with typed components, module composition, and parameterized
   tokens). The grammar is the maintained artifact: rules live in one place,
   not in regexes scattered across codebases. Source:
   `pubid/pubid-grammar` `definitions/*.pfs` and the module library
   (`definitions/modules/`: `national.prefix`, `iso.inner`, `iec.inner`,
   `edition.core`, `supplements.core`, `en.overlay`).

2. **A verified multi-engine parser stack over one grammar.** The grammar
   compiles (parsanol) to a checksummed artifact that every engine loads —
   no logic per engine, one contract:
   - Ruby gem `pubid` (the reference implementation, `lib/pubid/<flavor>/`);
   - TypeScript `pubid-ts` (npm), parity-tested against the corpus floor —
     byte-identical URNs against the Ruby reference (pubid-ts#162 at landing:
     99,686-row byte parity; the floor rises with every corpus round);
   - Rust `pubid-rs`, serving the same contract as CLI (`pubid-cli`), an MCP
     tool server (`pubid-mcp`, six tools, pubid-rs#33, merged), and a Web
     Assembly build (`pubid-wasm`) that powers the interactive playground on
     <https://www.pubid.com>. The resolution service (HTTP) is live:
     <https://pubid-resolver.crimson-ribose.workers.dev> (pubid-rs#31, merged).
   The artifacts are envelope-loaded and checksum-verified at first use
   (`pubid-rs/pins.yaml`; the gem's vendored twins in `data/parg/`).

3. **A byte-pinned URN form.** Each flavor emits the organization's own
   registered URN form where one exists (`#to_urn` — `urn:iso:std:` per
   RFC 5141, `urn:mrn:iho:pub:` per IHO's guidance, `urn:mrn:iala:pub:` per
   IALA's R1023/G1143/G1164), and PubID's own lossless `urn:pubid:` form
   (`#to_pubid_urn`) alongside it. The pubid form always round-trips through
   the full typed model (`Pubid.parse_urn(id.to_pubid_urn).to_hash ==
   id.to_hash`, corpus-wide, machine-checked by
   `spec/pubid/pubid_urn_contract_spec.rb`: emit, round-trip, injective,
   path-safe, facet-cut for every corpus identifier). Design:
   `docs/URN-SCHEMES.adoc` plus one scheme file per flavor
   (`lib/pubid/<flavor>/urn.adoc`).

4. **A versioned attested corpus.** `pubid/pubid-testsuite` is the
   language-neutral, YAML-readable conformance library every implementation
   must pass. Current coverage (coverage-matrix.json, generated 2026-12-20):
   **53 flavors, 131,092 cases — 128,579 canonical identifiers and 559 pinned
   negatives**; a further 1,954 ground-truth rows sit visibly in `_debt.yaml`
   where the reference cannot yet parse them — visible, never dropped. Every
   corpus round carries a provenance manifest
   (`tests/provenance.yaml`): the oracle gem commit, the grammar commit, and
   a per-flavor artifact SHA-256 — the attestation is reproducible, not
   asserted. The throughput protocol over the same corpus is
   `rake benchmark:corpus` in the gem.

## The worked example: the IHO MRN implementation

IHO's namespace, IHO's pattern; PubID is the implementation layer they can
adopt.

- **Their guidance.** S-100WG4, "MRN Guidelines for IHO" (the IHO Level
  guidance for publications): the Publications MRN
  `urn:mrn:iho:pub:<type>:<name>:<edition>[:…]` with five publication type
  codes — `bathy`, `cb`, `reg`, `per`, `spec` — and the dotted `x.y.z`
  edition (IHO's own S-98 metadata, `urn:mrn:iho:pub:spec:s98:1.0.0`, is the
  precedent PubID adopts verbatim). Source cited in
  `lib/pubid/iho/urn.adoc`.
- **Our grammar.** `grammars/iho.parg` in pubid-grammar, baked to the
  checksummed artifact (`data/parg/iho.parg` + `iho.json` in the gem; bake
  pinned at parsanol 1.5.1.0, ruby 3.4.8). The flavor's component law —
  edition, S-158 member, supplement, part, annex, appendix, volume, issue,
  with-year qualifier as first-class components — lives in
  `lib/pubid/iho/CLAUDE.md`.
- **Their URN, byte-pinned.** Every series emits the guidance form with the
  series-to-code binding 1:1 onto IHO's own five publication groups (S-11
  Part C Ed 1.0.0, section 1.2): `IHO S-44 5.0.0` →
  `urn:mrn:iho:pub:spec:s44:5.0.0`; `IHO S-158:102 1.0.0` →
  `urn:mrn:iho:pub:spec:s158-102:1.0.0`. All 184 canonical IHO corpus rows
  pin the exact `urn:mrn:iho:pub:` string per row
  (`pubid-testsuite/tests/iho/*.yaml`), and the corpus gates require every
  implementation to reproduce each representation byte-exactly — 100%
  coverage, machine-checked, not sampled.
- **The second receipt.** IALA's published MRN rules (R1023, G1143, G1164,
  published through the IALA MRN portal) are implemented the same way
  (`lib/pubid/iala/urn.adoc`, pubid#777), including the IHO-granted
  S-201..S-299 product specifications. Two bodies, two published MRN
  patterns, one implementation pattern.

## The co-maintenance offer

The body can adopt the grammar as its own maintained artifact. What transfers:

- **The grammar source.** The flavor's PFS definition and the module library
  it composes from — the body may take the definitions into a repository it
  owns (transfer or mirror) and keep PubID as the compiler-and-corpus service;
  or keep them in pubid-grammar with the body holding review authority over
  its own file. Either way the rules are readable prose-plus-tokens, not
  embedded code: `definitions/bsi.pfs` and
  `definitions/modules/national.prefix.pfsmod` are the worked shapes (the
  `national.prefix` module parameterizes the national-body head token — DIN,
  BS, NF, SS-, NEN-, UNE-, ÖNORM, CAN/CSA are one module with a different
  `prefixes` parameter).
- **The codegen pipeline.** `rake codegen:emit` in pubid-grammar emits the
  TS/Rust flavor substrates from the baked artifacts (pubid-grammar#158), and
  `rake codegen:check` fails when codegen drifts from the artifacts — the
  body's grammar change propagates to every engine through one gate.
- **The conformance corpus.** The body's rows in pubid-testsuite are its
  attestation ledger: canonical cases, the alias spellings it must keep
  parsing, the pinned negatives, and the provenance manifest pinning which
  grammar commit and artifact hashes produced the round.
- **The benchmark protocol.** `rake benchmark:corpus` measures parse
  throughput per flavor over the whole attested corpus, scoped by `FLAVOR=` —
  the same protocol the engines gate on.

## The credibility receipts

| receipt | artifact | status |
|---|---|---|
| Resolution service (identifier → parse + canonical URL + live chain, Workers) | pubid-rs#31 | live: https://pubid-resolver.crimson-ribose.workers.dev |
| MCP server — the six tools (`pubid_parse`, `pubid_urn`, `pubid_detect`, `pubid_resolve`, `pubid_flavors`, `pubid_validate`) over rmcp, stdio transport | pubid-rs#33, `crates/pubid-mcp` | merged |
| IANA `urn:pubid:` NID groundwork — the RFC 8141 Appendix A template, authored from the codec as source of truth | `docs/IANA-URN-NID-draft.md` (issue pubid#789, credibility pillar pubid#790) | pre-submission draft |
| Telemetry intake contract — the consumer miss format (`pubid-grammar-miss/v1`) and the loop miss → triage → round → corpus row → release → consumer re-verdict | `pubid-grammar/docs/TELEMETRY-INTAKE.md` (pubid-grammar#150) | shipped |
| Attestation flywheel — nightly harvest of real-world docidentifier strings from the relaton-data-* datasets into the corpus review queue | pubid-testsuite#131 | live (nightly) |
| Lossless URN contract over the full corpus | `spec/pubid/pubid_urn_contract_spec.rb` (emit / round-trip / injective / path-safe / facet-cut) | shipped; 101,917 unique pass-corpus identifiers attested at the NID draft's revision |

## What this is not

- Not a claim on any body's namespace. The organization's URN forms are
  emitted faithfully to the organization's own published grammar; where a
  body has published no URN rule, the flavor says so (the WMO flavor's
  `urn:mrn:wmo:` shape is recorded in `lib/pubid/wmo/urn.adoc` as PubID's
  proposed extension until a WMO rule exists).
- Not outreach. The contact, the presentation, and the relationship plan are
  in `docs/sdo/TARGETS.md` and `docs/sdo/RELATIONSHIP-PLAN.md`, and the
  outreach itself is the owner's.
