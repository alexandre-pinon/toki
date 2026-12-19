# Coding standards

Toki's own conventions. Vocabulary comes from `GLOSSARY.md`, decisions from `docs/adr/`.

## Layers

Shared data lives in `contexts/`: a context owns the fetch, the cached state and the error handling for its area. A screen with a one-off write or lookup calls a service directly. `services/` is the only layer that calls Supabase, `contexts/AuthContext.tsx` aside for `supabase.auth`. No data-fetching library: React context and state.

New imports use the `@/` alias.

## Types

- Domain types live in `types/<area>/`, camelCase fields, with the helpers about that type beside it (labels, guards, comparators, empty factories).
- A service maps rows to domain types in a module-private `fromDatabaseToDomain`, typed from `DBRow<"table">` (as in the meal and ingredient services; recipes and shopping list still map inline). New fields turn database `null` into `undefined`.
- Dates are `Temporal.PlainDate` in the domain and ISO strings at the database boundary.

## Errors

- Services throw: wrap every query in `getDbResponseDataOrThrow` or `getStorageResponseDataOrThrow`. A lookup that finds nothing returns `null`.
- Contexts catch network errors only (`isNetworkError`): the offline banner covers reads, `showNetworkErrorAlert` covers writes. A context may also handle a known constraint error (duplicate name) with an alert. Any other error is rethrown.
- User-facing messages are `Alert.alert` in French.

## UI

- Strings shown to users are French. Identifiers and comments are English.
- Styles are `StyleSheet.create` with tokens from `theme.ts` (`colors`, `typography`, `commonStyles`). Icons are `Ionicons` from `@expo/vector-icons`, or SVG components in `components/icons/` for custom ones.

## Database

- `supabase/schemas/` is the source of truth. Edit it, then generate the migration against the local stack with `supabase db diff -f <name>`, apply with `supabase migration up`, regenerate types with `supabase gen types --local > lib/database.types.ts`.
- `db diff` misses data changes and `alter policy`: write those as hand-written migrations, and drop then recreate a changed policy.
- Migrations stay generic: they never name a user, an email or a row id. User-specific data moves are one-off scripts run against production and left uncommitted.
- Every data table carries `household_id`, and its row-level security checks household membership (ADR 0002). Data rows are owned by `household_id`. `user_id` is a nullable author trace, dropped in BOO-75.
- Where logic lives:
  - SQL function, called through RPC or as a trigger, when the change must be atomic or touches rows the caller can't see under row-level security: join, leave, invite codes, seeding **Starter content**. Triggers that keep derived rows in sync count as atomic.
  - Edge function in TypeScript when it needs a secret or an external API: Apple token revocation.
  - App TypeScript for everything else. SQL holds no formatting and no French copy.
- The database fills `household_id` from the caller, the app never sends it.

## Checks

Before a commit: `npx tsc --noEmit` and `npx expo lint`, both clean.

The database is the only automated test seam: pgTAP tests under `supabase/tests/`, run with `supabase test db` against the local stack. A change to row-level security, a storage policy or a database function ships with its tests. No JS test runner.

Check UI changes in the simulator with the `ios-simulator` skill.

## Git

Branch `alex/boo-<NN>-<slug>` from the Linear ticket. Conventional commits, scoped where one fits, `feat(recipes): …`. One PR per ticket, squash-merged: the PR title becomes the commit on `main`.
