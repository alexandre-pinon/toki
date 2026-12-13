# Sign in with Apple only

Toki authenticates with Sign in with Apple alone. The app is iOS-only, and App Review guideline 4.8 requires Apple's option whenever Google is offered, so keeping Google adds a second flow for no audience. Sharing between people goes through households, not shared logins.

## Considered Options

- **Apple and Google**: kept the pre-release shared Google account working, at the cost of two auth flows and a confusing choice for new users.
- **Email codes**: would survive a membership lapse, but Supabase's built-in email only reaches project team members, so it needs a paid or self-run mail provider.

## Consequences

- Account deletion must revoke the Apple token, which needs a fresh authorization code, so deletion asks the user to sign in with Apple again.
- Agents cannot sign in with Apple unattended: development uses a dev-only email login against the local Supabase.
