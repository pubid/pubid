# Ractor safety: the Context architecture

`Pubid` can normalize, look up and parse identifiers inside non-main Ractors.
Ractor safety here is an architecture, not a set of patches: every piece of
class/module-level state is classified into one of two tiers (issues #886,
#899).

## The two tiers

Ruby forbids a non-main Ractor from writing a class or module instance
variable (`Ractor::IsolationError`), and reading an instance variable whose
value is not shareable raises too. The Context architecture splits state on
that rule:

1. **GLOBAL READ-ONLY content can be shared.** A table derived from immutable
   content is built on the main Ractor and published as a shareable snapshot
   (`Ractor.make_shareable`); every Ractor reads the same object. Constants
   deep-frozen with `Pubid::RactorSupport.shareable_value` are the same tier.
2. **CONTEXT information is likely not to be shared** unless explicitly
   useful and safe. A lazy memo lives per Ractor: on the main Ractor in an
   ivar of the owning module, in a worker Ractor in that Ractor's local
   storage (`Ractor.current[:pubid_ractor_local]`) — both through
   `Pubid::RactorSupport.store(owner)` — and each Ractor builds its own copy.

A worker that arrives before a snapshot exists falls back to building its
own context copy; no non-main Ractor ever writes a class/module ivar.

## GLOBAL READ-ONLY sites

| State | Built on the main Ractor | A non-main Ractor reads |
|---|---|---|
| `Pubid::Registry` flavors | `@flavors`; `@flavors_snapshot` republished on every `register`/`unregister` | the snapshot, plus its own Ractor-local `FLAVORS_SLOT` registrations |
| `Pubid::PubidUrn` schemas | the `@schemas` table; each flavor file binds `PubidUrnSchema = shareable_value(define(...))` | the flavor's shareable `PubidUrnSchema` constant (`TypeResolver.flavor_module` → `const_get`) |
| `Pubid::Ieee::Compaction` typed-stage sub-hash table | `@sub_hash_snapshot` on first use | the snapshot, or its own context copy (`store[:sub_hash]`) if the snapshot does not exist yet |
| `Pubid::Identifier.format_registry` | `@format_registry_snapshot` (`FormatRegistry#bind` republishes on every `register`) | the shareable snapshot |
| Shareable constants | `Pubid::RactorSupport.shareable_value` — `TYPED_STAGES`, `JOINT_PREFIXES`, every flavor's `PubidUrnSchema`, the `EqualityIgnored`/`SubsetMatch` arrays, `IdentifierMetadata::Metadata` | the constant directly |
| `Iala::Identifiers::GeneralAssembly.type_letter_aliases` | `shareable_value(letters)` | the frozen array |

## CONTEXT sites

All through `Pubid::RactorSupport.store(owner)`:

- per-flavor `identifier_types`, `by_short`, `by_letter`, `all_typed_stages`,
  `locate_stage` memos;
- `Pubid.routing_table`, the `accepts_anything?` / `accepts_bare?` probe
  memos, the `eager_load_flavors!` flag;
- `Pubid::Core::UpdateCodes` cache and flavor list, `Pubid::Parg::Artifact`
  artifacts, `Parg::Model` registry;
- `Ieee::Compaction` context fallback (`store[:sub_hash]`);
- `Conformance::Pending` registry, keyed by PATH (spec temp dirs).

## Rules for new state

Classify before writing code:

- **Derived from constants, immutable and substantial?** Publish a shareable
  snapshot from the main Ractor. `Pubid::Registry` is the template: a live
  table on main, a frozen `@…_snapshot` republished on every main-side
  mutation, workers reading the snapshot (or their own Ractor-local slot).
- **Cheap lazy memo or per-Ractor state?** `Pubid::RactorSupport.store(owner)`.
  Never write a class/module ivar from a worker.
- **Declared once at load and re-read?** Freeze with
  `Pubid::RactorSupport.shareable_value`.

## Specs

`spec/pubid/ractor_spec.rb` reads both tiers from a non-main Ractor. The full
parse-in-a-worker examples are gated on two dependency capabilities —
lutaml#1797 (implicit-collection-default metadata snapshot) and parsanol#691
(Ractor-safe PARG preprocess dispatch) — and the gated sweep parses one
canonical sample of every registered flavor inside a worker. Adding a flavor
means adding its sample to `flavor_samples`; the coverage example enforces it.

Related: issues #886, #899, #893.
