# The SDO target list, ranked

Per-target analysis for the PubID adoption program (pubid#807, umbrella
pubid#809). The offer itself is `docs/sdo/PROPOSAL.md`. Outreach is the
owner's; this file is the analysis the outreach draws on.

Corpus numbers are from `pubid-testsuite/coverage-matrix.json` (generated
2026-11-30): `canonical` = canonical cases, `debt` = ground-truth rows the
reference cannot yet parse (visible in `_debt.yaml`), `neg` = pinned
negatives.

## 1. ISO/TC 154 — the natural first committee

**Rationale.** A committee whose working material *is* identifiers and
registries: its portfolio includes ISO 8601 (date and time representation),
ISO 6523 (structure for the identification of organizations, with its
registration-authority machinery), and the ISO 15459 series (unique
identification of transport units). A body that standardizes identifier
schemes is the most natural first audience for a proposal about identifier
scheme implementation — and the largest body in the corpus already has a
deep grammar here.

**Existing coverage.** `lib/pubid/iso/` — 7,652 canonical cases, 6 debt, 3
negatives (`pubid-testsuite/tests/iso/`); the joint forms ride
`lib/pubid/iec/` (12,357 canonical; ISO/IEC and ISO/IEC/IEEE copublished
documents) and `lib/pubid/ieee/` (9,414 canonical). The ISO flavor carries
the stage model, the TR/TS/IWA/PAS type system, the ISO Guides, and the two
URN forms (`urn:iso:std:` per RFC 5141 — lossy by RFC 5141's own design, no
year slot — and the lossless `urn:pubid:iso:` scheme,
`lib/pubid/iso/urn.adoc`).

**Contact surface.** The TC 154 plenary and its working groups. The
identifier-and-registration agenda items (ISO 6523's registry operation,
ISO 15459's issuing-agency structure) are where machine-readability of
identifiers is a live concern.

**What we present.** The ISO flavor as the proof of depth: one grammar
covering the printed scheme's full stage and type system; the RFC 5141 gap
(a published URN form that drops the year — the compliance report against
RFC 5141-bis is `docs/RFC-5141-BIS-COMPLIANCE-REPORT.md`) alongside the
lossless
complement; the corpus row counts; the playground parsing TC 154's own
published references live.

**Co-maintenance shape.** The ISO PFS definition and the `iso.inner` module
as the committee's own maintained artifact; corpus rows for ISO 6523/15459
registration records as the registry machinery's test surface; the
telemetry loop wired to their catalogue systems so unparseable references
become grammar rounds.

## 2. IHO — deepen beyond S-1xx publications

**Rationale.** The worked example already exists (see
`docs/sdo/PROPOSAL.md`): IHO published its MRN pattern; PubID implements it
byte-pinned, corpus-wide. The deepening target is the S-100 MRN registry
alignment — MRNs in the S-100 ecosystem extend past the publications series
into product specifications and registry entries, and the flavor's
S-158 framework-publication model (issue pubid#774) is exactly the shape
that registry work needs.

**Existing coverage.** `lib/pubid/iho/` — 184 canonical cases, every one
pinning its `urn:mrn:iho:pub:` representation byte-exactly
(`pubid-testsuite/tests/iho/`); the component model (edition, S-158
member, supplement, part, annex, appendix, volume, issue, with-year
qualifier, S-4 loose-leaf specs with the reserved-number table
`data/iho/s4-reserved-specs.yaml`); grammar `grammars/iho.parg` in
pubid-grammar, artifact checksum-verified. The neighboring IALA flavor
(`lib/pubid/iala/`, 880 canonical) implements IHO-granted S-201..S-299
product specifications under IALA's own published MRN rules (pubid#777) —
the two bodies' shared ecosystem is already modeled.

**Contact surface.** The IHO body that owns the S-100 framework and the MRN
guidelines — the S-100WG4 guidance document's owning working group, under
the Hydrographic Services and Standards Committee (HSSC) structure. The
exact body and meeting are the owner's outreach to identify.

**What we present.** The worked example end-to-end: their guidance
document, our grammar file, the 184/184 byte-pinned URN rows, the round
trips. The S-158 colon-designator model as the demonstration that compound
publication numbers unify to one identity (`S-158 Part S-102 0.2.0`,
`S-158-S-102`, `S-158:102 0.2.0` → one URN, order-stable).

**Co-maintenance shape.** Transfer or mirror `grammars/iho.parg` plus the
flavor's reserved-specs data into IHO-owned infrastructure, with pubid
continuing as the compiler, corpus, and multi-engine service; IHO holds
review authority over its own grammar file and the corpus rows carry IHO
rulings in the contract registry (`pubid-testsuite/tests/_contracts.yaml`
is the existing mechanism for expectation-vs-implementation rulings).

## 3. WMO — WCMP2 metadata identifiers

**Rationale.** WMO's metadata infrastructure (the WMO Information System,
the WMO Core Metadata Profile WCMP2) needs stable document identifiers to
reference the publications and technical regulations the metadata
describes. PubID already implements WMO's printed identifier scheme, with
the prefix-law ruling as a receipt of exactly the kind of hygiene a
metadata profile needs.

**Existing coverage.** `lib/pubid/wmo/` — 40 canonical cases, 12 debt, 12
negatives (`pubid-testsuite/tests/wmo/`); the widening landed the volume
faces, compound editions, and the TD/JCOMM/GAW series (pubid#768). The
prefix law (`lib/pubid/wmo/CLAUDE.md`): `WMO/TD-No. 1265` parses, bare
`TD-No. 1265` and `IMO/TD-No. 259` reject — a publisher token is mandatory,
because a prefix nobody owns is an identifier nobody can route.

**Honest-MRN note.** WMO has published no `urn:mrn:wmo:` rule that we have
found; the flavor's `urn:mrn:wmo:pub:` emission is recorded in
`lib/pubid/wmo/urn.adoc` as PubID's proposed extension following the IALA
pattern, until a WMO rule exists. The proposal says so — the flavor never
invents an official form and claims it as theirs.

**Contact surface.** The WMO secretariat's infrastructure teams behind WIS
and the metadata profile maintenance.

**What we present.** The flavor as implemented; the widening ruling and the
prefix law as the demonstration of discipline (the grammar rejects
unowned spellings rather than guessing); the corpus floor; the question of
whether WMO wants to publish its own MRN rule and have us re-key the
emission to it.

**Co-maintenance shape.** The WMO PFS definition as WMO's artifact; the
debt rows (12) as the first joint triage round; on a published WMO URN
rule, the flavor re-keys emission to the official form the way the IHO
flavor did when the MRN guidance landed.

## 4. CEN/CENELEC — the EN face, composed

**Rationale.** The European standardization system's EN designation is the
hub every European national body's identifiers adopt through; and the
module-composition proof flavor (`cen_pfs`) exists precisely for this
face.

**Existing coverage.** `lib/pubid/cen_cenelec/` — 189 canonical cases, 16
debt, 14 negatives (`pubid-testsuite/tests/cen_cenelec/`); the PFS-composed
EN face `lib/pubid/cen_pfs/` — 190 canonical — measured against the coded
flavor over the parity ledger (`spec/pubid/cen_pfs/parity_spec.rb`); the
Estonian EVS flavor `lib/pubid/evs/` (35 canonical) as the national-body
adoption template; the `en.overlay` module in pubid-grammar's library.

**Contact surface.** The CEN-CENELEC Management Centre — the
catalogue/metadata side, where EN identifiers feed e-services.

**What we present.** Two things at once: the EN grammar, and the fact that
it composes from the module library (the measured boundary of what the
modules absorb is recorded in the parity ledger — composition is real, not
aspirational).

**Co-maintenance shape.** The EN face definition plus `en.overlay` as
CEN-CENELEC's maintained artifact; the national bodies' adoption faces
compose from it through `national.prefix` rather than being re-derived per
body.

## 5. National bodies — DIN, AFNOR, SIS via the national.prefix module

**Rationale.** The hardest part of a national body's identifiers — the
national prefix over an adopted ISO/EN/IEC inner — is already a
parameterized module: `definitions/modules/national.prefix.pfsmod`. DIN,
BS, NF (AFNOR), SS- (SIS), NEN-, UNE-, ÖNORM, CAN/CSA are the same module
with a different `prefixes` parameter. The composition proof is shipped:
`bsi_pfs` attests 843 canonical rows with the fail-closed rejection ledger
recording the composition boundary (`pubid-testsuite/tests/bsi_pfs/`,
`_status.yaml` `attestation: pfs-identity`), measured against the coded
`lib/pubid/bsi/` flavor (1,500 canonical).

**Existing coverage.** `lib/pubid/bsi/` + `lib/pubid/bsi_pfs/` (the
composed BS face); `lib/pubid/evs/` (Estonia, its own flavor); the module
library. No DIN/AFNOR/SIS flavors yet — that is the offer, not a gap to
hide: a new body composes from existing modules and lands with corpus rows
in the same change.

**Contact surface.** The standards-IT / digitalization units that run the
bodies' catalogues and document services (committee level is not where
this lands).

**What we present.** The `national.prefix` module text itself — one page of
parameters and hooks, their token as data; the BS composition proof; the
codegen pipeline that turns their definition into all three engines.

**Co-maintenance shape.** Each body owns its composed definition (the
`.pfs` file) and its prefix parameter; pubid compiles, attests, and serves
the engines. National irregularities (the BS `+A1` amendment numbering is
the module's canonical example) drop to a coded hook beside the body's
definition.

## Ranking note

1–3 are the owner's named priorities and differ in kind: TC 154 is the
committee whose subject matter is identifiers (scheme-level fit), IHO is
the worked example already implemented (deepen it), WMO is the flavor whose
rulings demonstrate the discipline a metadata profile needs. 4–5 extend the
same proof along the European and national axes, where the composition
machinery makes each additional body cheaper than the last.
