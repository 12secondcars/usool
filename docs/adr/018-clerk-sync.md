# ADR 018: Optional account and sync with Clerk (Phase 2)

## Status
Proposed. Nothing is built and no dependency is added. Needs Josh's decision and `code-reviewer`'s privacy review before any code, and a doubt review of the migration and RLS policies when they are written.

## Date
2 Dec 2026

## Context
- ADR 006: no accounts in the MVP; the device is the source of truth, so losing the phone loses progress. ARCHITECTURE §12, the PRD stack table and the Roadmap decision log (1 Dec 2026) plan an optional "Back up and sync" in Phase 2, with Clerk.
- Religious affiliation is sensitive personal data (`docs/privacy.md`). An account ties a real identity (an email address, or an Apple relay address) to the fact that someone uses Usool, and synced progress and prayer logs show how they practise.
- App Review 5.1.1(v): an app that offers account creation "must also offer account deletion within the app", and features that don't need an account must work without a login. 4.8: an app that offers a third-party login must also offer one that limits data to name and email and lets the person keep their email private.
- The MVP database: RLS on every table, no policies for `anon` or `authenticated`, table privileges revoked from the Data API roles, and the API server's `usool_api` role as the only way in (`supabase/migrations/20261201000000_mvp_tables.sql`).
- Clerk sends webhooks through Svix, at least once, not always in order, and "not guaranteed to be delivered immediately or at all" (Clerk webhooks docs), so a webhook can't be the only deletion path.
- Supabase's Clerk integration (third-party auth) expects Clerk session tokens with `role: authenticated`. The older JWT-template integration has been "no longer recommended" since 1 April 2025 (Supabase docs).

## Decision (proposed)
1. **Opt-in, never required.** Settings gets "Back up and sync", off by default. Nothing in the MVP flow changes and no feature needs an account. Sign in with Apple (Hide My Email offered by default) and email with a one-time code, both through Clerk. No social logins.
2. **Sync the minimum.** Three tables, as ARCHITECTURE §12 names them:
   - `user_progress`: `lesson_id`, `status`, `started_at`, `completed_at`, `last_block_id`, `content_version`, `updated_at`
   - `user_prayer_log`: `date`, `prayer`, `marked_at`, `deleted_at` (a tombstone, so unmarking a prayer syncs)
   - `user_notes_meta`: `lesson_id`, `has_note`, `updated_at`, never the text

   Not synced: the profile (school, intention, location, place, time zone), intention and reflection text, check-in answers, heart check-ins, dhikr counts, the prayer-time cache and notification schedule. Syncing any note text needs its own decision with end-to-end encryption.
3. **The Data API stays closed; FastAPI is the only path.** Every table has `user_id text not null` (the Clerk user id, the token's `sub`), RLS enabled, and policies only for a new role `usool_sync` (no `BYPASSRLS`) that compare `user_id` with `auth.jwt()->>'sub'`. Nothing is granted to `anon` or `authenticated`. A `/me/*` route verifies the Clerk session token against Clerk's JWKS (signature, issuer, expiry, not-before), then in one transaction runs `set local role usool_sync` and sets `request.jwt.claims` to the verified claims, so a query bug in the API still can't reach another person's rows. The app never calls Supabase directly, so registering Clerk as a Supabase third-party provider isn't needed on this path.
4. **Routes.** `GET /me/sync?since=` and `POST /me/sync` (batched changes, Pydantic-validated, size-limited); `DELETE /me` (deletes the rows, then the Clerk user through Clerk's Backend API); `POST /webhooks/clerk` (Svix signature checked with a secret held only in the server's environment; `user.deleted` deletes the rows; idempotent on `svix-id`). Rate limits per Clerk subject on `/me/*` (slowapi key function; a Redis token bucket if more than one API instance runs) and per IP on the webhook.
5. **Merging.** Last write wins per row on `updated_at`. The prayer log merges as a set, with tombstones for unmarked prayers.
6. **On the device.** `UsoolSchemaV2` adds a stable `syncId` and `updatedAt` to the synced models and a tombstone for prayer log deletes, with a V1 to V2 stage that DB-2 tests against the committed V1 store (G1-46). The Clerk session lives in the Keychain.
7. **Deletion and export.** "Delete my account" in Settings deletes the server rows and the Clerk user; the data on the phone stays unless the person also resets it. Turning sync off offers "Also delete my backup". "Export my data" includes what is synced.
8. **Identity stays out of everything else.** Never log a token or a `sub`. Sentry never gets a user. PostHog never calls `identify` (ADR 008 unchanged).
9. **Dependencies, each with an ADR line when built, none now:** the Clerk iOS SDK; a JWT and JWKS verifier for FastAPI (PyJWT's JWKS client or Clerk's Python Backend SDK); Svix's Python library. Under the frozen ST-5 the Clerk iOS SDK would enter as vendored code, like ADR 020, unless Josh amends ST-5.
10. **Disclosure.** Clerk becomes a processor of email addresses (a cross-border transfer for Canadian users under PIPEDA): privacy policy, Clerk's DPA, and the App Store label adds Contact Info and User Content as "linked to you" for people who sign in. `code-reviewer` updates `docs/privacy.md` and `docs/threat-model.md` in the same PR as any code.

## Consequences
- People can keep their progress across phones, and nobody who doesn't sign in is affected.
- For people who do sign in, their identity is linked to their religious practice on a server. Minimising what syncs, keeping note text off the server and in-app deletion limit that, but don't remove it.
- More surface to secure and review: authentication, a webhook, three tables and their RLS policies (doubt review), and a SwiftData V2.
- Clerk's cost (free tier at this scale, Roadmap §6) and App Review's account rules apply from the release that ships it.

## Alternatives considered
- **iCloud sync through SwiftData and CloudKit**: No account of ours and the data stays in the person's own iCloud. But Android (Phase 3) can't use it, and SwiftData's CloudKit mode doesn't allow the unique constraints `UsoolSchemaV1` relies on. Worth revisiting if Android is dropped (open question).
- **The app calls Supabase's Data API with the Clerk token**: Fewer API routes, but it opens the Data API, which is closed today, and makes RLS the only barrier.
- **Supabase Auth instead of Clerk**: One vendor fewer; the PRD and Roadmap chose Clerk. Either fits this design.
- **An anonymous backup code, no account**: No email at all, but a lost code means lost data and no way to delete on request.

## Open questions (Josh)
1. Clerk or iCloud, given the Android plans?
2. Should intention or reflection text ever sync? If yes, only end-to-end encrypted, in a later ADR.
3. Should check-in answers sync, or only lesson status?
