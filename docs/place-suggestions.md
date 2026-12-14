# Place suggestions MVP

Status: backend and dashboard deployed to production on 2026-12-06; flag off.
Development was explicitly excluded from this deployment by the owner. Mobile
changes remain local; device and two-account end-to-end checks remain pending.

Users submit one to five photos (the first is the cover), name, type, county and
optional directions/map link. The cover travels with the suggestion; each extra
photo is added by its own `add_photo` request so every decode stays small, and
is stored in `place_suggestion_photos` (slots 2-5). If an extra fails after the
suggestion is sent, the user is told and the rest are kept. On approval the
reviewer picks which extras to publish; all are credited to the contributor.
Current GPS is optional and only requested when the user confirms they are at
the place. Photo GPS is an untrusted, private hint. Publication requires an
independently verified pin, county, source and public-place eligibility.

Suggestions earn no Passport credit. Existing check-ins remain a separate flow;
distinct-place progress already counts distinct place IDs. Reviewers must reject
duplicate venues and artificial subdivisions that would multiply credit.

## Security contract

- No direct client access to the suggestion table; user RPCs return sanitized data.
- Required photo consent is versioned and timestamped.
- Submitted files cannot be replaced by the client.
- Pending and clarification states count against the pending limit. Withdrawal
  retains the record so it cannot reset the rolling daily limit.
- Approval records the reviewer and independent verification source. Approval
  and storage work must be retry-safe, with durable cleanup records.
- Account changes must clear lists, forms and pending asynchronous results.
- AI drafting is manual, reviewer-only, and never authorizes publication.

## Rollout

Build and verify locally, then validate in development with two users and an
editor before enabling the flag. Privacy-policy copy
must describe private location/EXIF hints before enabling submissions.

## Deployment

Deploy all three functions with the Supabase CLI from this repo:

```
supabase functions deploy submit-place-suggestion --use-api
supabase functions deploy review-place-suggestion --use-api
supabase functions deploy cleanup-place-suggestions --use-api --no-verify-jwt
```

`submit` and `review` keep JWT verification on and independently authenticate the
signed-in user or reviewer. `cleanup` uses `--no-verify-jwt` and requires the
dedicated `PLACE_SUGGESTION_CLEANUP_SECRET` in the `x-cleanup-secret` header.
It rejects requests without that secret; it is not a public cleanup action.

Production has the hourly `place-suggestions-cleanup` pg_cron job (minute 17).
Its dedicated secret is held in Vault as `place_suggestions_cleanup_secret` and
in Edge Function secrets; never expose it to the app or dashboard. Cleanup
deletes orphaned private files and retires outbox rows for published copies.

Production migration: `20261205100000_place_suggestions.sql`, applied and
recorded atomically. Dashboard main: `6244420`. Rollback: leave the feature off
and revert the dashboard commit if needed; retain suggestion data and migration.

## Verification

Passed: isolated migration tests (31 checks; spatial helpers stubbed), production
schema dry run with rollback, 8 focused Flutter tests, focused analyzer and
architecture checks, 3 Edge image/request tests, function type checks, dashboard
lint/build and mocked browser loading/account/retry checks. Dashboard queue
screenshots inspected at desktop and narrow width. Public production bundle
contains the new feature; unauthenticated submit/review requests return 401.
No physical-device visual/transition check or live two-account submission and
moderation flow has been performed. Existing published mobile builds do not gain
these screens merely by enabling the backend flag.

## Notifications

`20261206120000_place_suggestion_push.sql` queues a push (email when there is
no device) when a suggestion becomes approved, rejected or needs_location. It
reuses the `photo_review` kind, so it follows the "Photo reviews" setting. Each
decision is its own message and the tap opens My suggestions (`my_suggestions`
destination). Withdrawing does not notify. Needs the migration applied; no edge
function change.

