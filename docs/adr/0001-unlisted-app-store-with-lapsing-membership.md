# Unlisted App Store release with a lapsing membership

Toki ships on the App Store as an unlisted app (link-only) for friends and family, iOS only. The Apple Developer membership is renewed only when a native change or a new member needs it, and lapses otherwise: the listing disappears, installed copies keep working, JS-only fixes still ship through EAS Update, and renewing restores the listing within 24 hours without resubmission. Backend stays on free tiers (Supabase, Expo).

## Considered Options

- **Ad hoc or TestFlight builds**: die with the membership (certificate revoked, TestFlight builds expire after 90 days), so they force paying every year.
- **Public App Store listing**: same work, but Apple's guidelines steer friends-and-family apps away from public listing.

## Consequences

- A member who signs out or changes phone during a lapse cannot sign back in or reinstall until renewal. The rule during a lapse is: never sign out.
- Android is out until the design is redone for it.
