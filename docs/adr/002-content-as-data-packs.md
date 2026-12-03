# ADR 002: Content as validated data packs, bundled; downloads for corrections only

## Status
Accepted (tooling now Python, see 015)

## Date
29 Nov 2026

## Context
Religious content must be correct and reviewable (ARCHITECTURE §1 driver 1). Reviewers read text, not code, and the app must work offline.

## Decision
All lesson, word, name and check-in text lives in `content/` as YAML and Markdown. A build step validates it and emits a versioned, SHA-256 hashed content pack that is bundled in the app. The app downloads a newer pack only for corrections, and only if the hash and schema version check out. Lesson text never lives in Swift.

## Consequences
- Text changes are readable diffs that `code-reviewer` and Josh can approve.
- One renderer with six templates serves all 49 lessons.
- Corrections can ship within 24 hours without App Review (ARCHITECTURE §5.4).
- The tooling moved from TypeScript to Python when the stack changed. See [ADR 015](015-python-content-tools.md).

## Alternatives considered
- **Lesson text in Swift or Markdown shipped inside views**: Reviewers would have to read code, and a text fix would need a full release.
- **Fetch all content from a server at runtime**: Breaks offline use and adds a failure mode at prayer time.
