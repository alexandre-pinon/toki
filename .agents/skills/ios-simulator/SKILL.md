---
name: ios-simulator
description: Drive Toki in the iOS simulator. Use to run the app, see a screen, tap through a flow, or take a screenshot.
---

# iOS simulator

AXe drives the simulator through the accessibility tree, the way Playwright drives a page. `simctl` handles device lifecycle. Every `axe` command needs `--udid`.

## Loop

1. Pick a device: `xcrun simctl list devices available | grep iPhone`, export its id as `UDID`. Boot it: `xcrun simctl boot "$UDID"; xcrun simctl bootstatus "$UDID" -b`.
2. Build once per native change (new package, config plugin, `app.config.js` native field). JS-only changes skip this.
   ```bash
   APP_PROFILE=dev npx expo prebuild --platform ios --clean
   cd ios
   xcodebuild -workspace TokiDev.xcworkspace -scheme TokiDev -configuration Debug \
     -sdk iphonesimulator -destination "id=$UDID" -derivedDataPath build/dd \
     IPHONEOS_DEPLOYMENT_TARGET=15.1 build
   xcrun simctl install "$UDID" build/dd/Build/Products/Debug-iphonesimulator/TokiDev.app
   ```
3. Start Metro in the background: `APP_PROFILE=dev npx expo start --dev-client --port 8081`.
4. Open the dev client on Metro: `xcrun simctl openurl "$UDID" "exp+toki://expo-development-client/?url=http%3A%2F%2Flocalhost%3A8081"`, then `axe tap --label Open --element-type Button --udid "$UDID"`. On first load the dev menu shows: `axe tap --label Continue`, then `axe tap --label Close`. Later openurls skip the Open button.
5. Sign in: the dev build talks to the local Supabase (`supabase start` first) and shows "Connexion locale (dev)" under the Google button, prefilled with `alice@example.com` / `password123`. `axe tap --label "Se connecter par email" --udid "$UDID"`. Other seeded users are in the README table, same password. To switch: `axe tap --label Email`, select all with `axe key-combo --modifiers 227 --key 4`, delete with `axe key 42`, `axe type 'bob@example.com'`, then `axe key 40` (Return) so the keyboard stops covering the button. Sign out: Profile tab, "Déconnexion". Seeded data: `supabase/seed.sql`.
6. Read before acting: `axe describe-ui --minimal-keys --udid "$UDID"`. Tap by `--label` or `--id`, never coordinates when a label exists. `axe type 'text'`, `axe gesture scroll-down`, `axe screenshot --output /tmp/x.png` then read the PNG.

## Gotchas

- `npx expo run:ios` fails on Xcode 27 ("Can't determine id of Simulator app"): Xcode 27 ships no Simulator.app. Use `xcodebuild` above.
- Pods built for iOS 12 fail Xcode 27's 15.0 floor: keep the `IPHONEOS_DEPLOYMENT_TARGET=15.1` override.
- `ios/` is gitignored prebuild output. A stale one breaks the build (dead `NODE_BINARY` in `ios/.xcode.env.local`, native module versions behind `package.json`, seen as a Worklets version mismatch red box). Fix: rerun step 2 with `--clean`.
- A red box naming a JS error: read its labels with `describe-ui`, fix, Metro reloads.
