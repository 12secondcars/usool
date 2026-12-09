# ADR 015: Content tools in Python with Pydantic; JSON Schema is the contract with Swift

## Status
Accepted (1 Dec 2026)

## Date
1 Dec 2026

## Context
ADR 002's tooling was TypeScript. With a Python backend, one language and one validation library serve both. Content must be checked mechanically and reviewed by a human.

## Decision
`tools/extract_prototype` and `tools/build_content` are Python, managed with uv, and validate with Pydantic. The build emits the hashed content pack, a manifest and `content-schema.json`. Swift `Codable` models are tested against that schema and the real pack.

Review records. Each lesson has a ReviewRecord in `content/reviews/*.yaml` with a `status: pending | approved` field (Roadmap §7, 1 Dec 2026, conservative reading H-23). CI always fails a stale content hash. `pending` is allowed until the launch gate, where every record must be `approved`. There is no separate scholar review (H-02, removed by Josh on 1 Dec 2026): `code-reviewer` source-checks content against the pinned sources and Josh approves. Only Josh sets a record to `approved`. Quran Arabic is compared byte for byte to the pinned quranenc.com Uthmani snapshot.

Nulls in the pack (3 Dec 2026). The pack writes a null value by leaving its key out (`exclude_none` in `tools/build_content/pack.py`), and the Swift models decode a missing key and a null the same way. So every nullable field is optional in `content-schema.json`. `Stage.dimension` and `WordChip.wordId` were the only required-and-nullable fields, which meant the built pack did not meet the schema (4 stages and 8 word chips leave the key out). Both are now optional with a default of null. The pack bytes and `schemaVersion` 1.0.0 are unchanged, because the change only relaxes the schema: every pack the old schema accepted, the new one accepts. `tools/build_content/tests/test_pack_contract.py` checks the built pack and the bundled copy against the schema, key for key.

## Consequences
- A schema change on either side fails CI.
- A stage in `content/stages.yaml` may leave `dimension` out, and that reads as null. Today all seven stages state it.
- Nothing is marked approved without Josh.
- H-23 asks Josh to confirm this reading by 8 Dec 2026.

## Alternatives considered
- **TypeScript tools (ADR 002's original)**: A second language for no benefit.
- **Hand-maintained schema**: Drifts from the Swift models.
