# The household owns all data

Every recipe, meal, ingredient, shopping item and image belongs to a household, never to a user. Each user is a member of exactly one household, all members have equal rights, and a new user starts in a solo household seeded with starter content. Row-level security checks household membership.

## Considered Options

- **Per-user data with one shared ingredient catalog**: simplest, but a couple sharing one plan has to share one login, which Sign in with Apple cannot do (one Apple ID per device).
- **Per-user data with a shared account**: what the app did before release, on one Google account.
