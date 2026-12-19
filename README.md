# Toki

A shopping list app built with Expo and Supabase.

## Local development

1. `pnpm install`
2. `supabase start`: applies `supabase/migrations/` and loads `supabase/seed.sql`. `supabase db reset` reloads them.
3. `APP_PROFILE=dev npx expo start --dev-client`: the dev profile points at the local stack and shows an email login under the Google button.

Seeded users, all with password `password123`:

| Email | Data |
| --- | --- |
| `alice@example.com` | shares a Household with Bob: 3 Recipes, 2 upcoming Meals, their Shopping items and one added by hand |
| `bob@example.com` | same Household as Alice |
| `chloe@example.com` | empty Solo household |
| `oscar@example.com` | another Household with 1 Recipe and 1 Meal |

Preview and prod builds read `EXPO_PUBLIC_SUPABASE_URL` and `EXPO_PUBLIC_SUPABASE_ANON_KEY` and show no email login.

## Tests

`supabase test db` runs the pgTAP tests in `supabase/tests/` against the local stack. `supabase/tests/household_isolation_test.sql` shows how to act as a seeded user through JWT claims. CI (`.github/workflows/ci.yml`) runs typecheck, lint and these tests on every pull request.

## Account deletion

`supabase/functions/delete-account` revokes the user's Sign in with Apple token, then deletes the user. It reads these edge function secrets, set with `supabase secrets set` and never committed:

| Secret | Value |
| --- | --- |
| `APPLE_TEAM_ID` | Apple developer Team ID |
| `APPLE_KEY_ID` | id of the Sign in with Apple `.p8` key |
| `APPLE_PRIVATE_KEY` | the `.p8` key contents |
| `APPLE_CLIENT_IDS` | allowed bundle ids, comma-separated: `com.alexandrepinon.toki,com.alexandrepinon.toki.preview,com.alexandrepinon.toki.dev` |

Locally, `supabase functions serve` runs it. Email users skip the Apple step.

## Features

- Create, read, update, and delete shopping list items
- Organize items by categories
- Support for different units of measurement
- Real-time updates with Supabase
- Offline support with local storage

## Tech Stack

- [Expo](https://expo.dev)
- [React Native](https://reactnative.dev)
- [Supabase](https://supabase.com)
- [TypeScript](https://www.typescriptlang.org)
- [Expo Router](https://docs.expo.dev/router/introduction/)

# Welcome to your Expo app 👋

This is an [Expo](https://expo.dev) project created with [`create-expo-app`](https://www.npmjs.com/package/create-expo-app).

## Get started

1. Install dependencies

   ```bash
   npm install
   ```

2. Start the app

   ```bash
   npx expo start
   ```

In the output, you'll find options to open the app in a

- [development build](https://docs.expo.dev/develop/development-builds/introduction/)
- [Android emulator](https://docs.expo.dev/workflow/android-studio-emulator/)
- [iOS simulator](https://docs.expo.dev/workflow/ios-simulator/)
- [Expo Go](https://expo.dev/go), a limited sandbox for trying out app development with Expo

You can start developing by editing the files inside the **app** directory. This project uses [file-based routing](https://docs.expo.dev/router/introduction).

## Get a fresh project

When you're ready, run:

```bash
npm run reset-project
```

This command will move the starter code to the **app-example** directory and create a blank **app** directory where you can start developing.

## Learn more

To learn more about developing your project with Expo, look at the following resources:

- [Expo documentation](https://docs.expo.dev/): Learn fundamentals, or go into advanced topics with our [guides](https://docs.expo.dev/guides).
- [Learn Expo tutorial](https://docs.expo.dev/tutorial/introduction/): Follow a step-by-step tutorial where you'll create a project that runs on Android, iOS, and the web.

## Join the community

Join our community of developers creating universal apps.

- [Expo on GitHub](https://github.com/expo/expo): View our open source platform and contribute.
- [Discord community](https://chat.expo.dev): Chat with Expo users and ask questions.
