# BRUM Delivery (repo prefix `mnd`)

Sri Lanka delivery, rides and jobs platform (customer, shop, rider, admin) on one Firebase backend; customer web is mnd.lk.

## Stack
- Apps: Flutter (CI uses 3.44.9), Riverpod (not Bloc), go_router, Firebase, Google Maps.
- Backend: Cloud Functions in TypeScript; Firestore only. Project `mnd-masterndelivery`, region `asia-south1`.
- Admin: plain HTML/CSS/JS, no build step.

## Folder map
- `mnd_customer/`: customer app (Android + web). Also owns `firestore.rules`, `firestore.indexes.json`, `storage.rules`, hosting targets
  - `lib/app` (router, di, providers), `lib/core`, `lib/features/<name>/{data,domain,presentation}`, `tool/` (build scripts)
- `mnd_rider/`: rider app (`lib/features/`, `docs/FIRESTORE_*.md`)
- `mnd_shop/`: shop owner app (`lib/features/`)
- `mnd_web/`: admin dashboard + legal pages (`js/core`, `js/views`)
- `mnd_admin/`: empty placeholder
- `functions/src/`: all functions, exported from `index.ts`; tests are `*.test.ts` beside the code
- `rules-test/`, `tools/firestore_rules_tests/`: security rules tests
- `k6/`: load tests on emulators. `tools/`: vendored node/firebase-cli, seed script

## Commands (from repo root)
Install: `cd functions && npm ci`; `flutter pub get` inside each app; `npm install` in a rules-test folder.

Dev:
```powershell
.\run_dev.ps1 -app mnd_customer      # Pixel_10a emulator + flutter run (also mnd_rider, mnd_shop)
cd mnd_rider; .\run_dev.ps1          # rider with Maps key from android/local.properties
cd functions; npm run serve          # functions + firestore emulators
```
Lint / typecheck / test:
```powershell
cd mnd_customer; flutter analyze; flutter test            # same in mnd_rider, mnd_shop
cd mnd_customer; flutter test --platform chrome           # required before a web deploy
cd functions; npm run build                               # tsc = typecheck
cd functions; npm test                                    # builds, then node --test
cd functions; npm run test:emu                            # emulator test
cd rules-test; npm test                                   # orders rules; npm run test:peak
firebase emulators:exec --only firestore "node tools/firestore_rules_tests/run_tests.mjs"
```
`functions` has an `npm run lint` script but no ESLint config file, so do not count it as a check.

Build:
```powershell
cd mnd_customer; powershell -File tool/build_web.ps1          # release web
cd mnd_customer; powershell -File tool/build_android.ps1      # .aab (-Apk, -Debug)
cd mnd_shop; flutter build appbundle --release
```

## Deploy (manual; only when asked; read `CONTRIBUTING.md` first)
```powershell
firebase deploy --only functions,firestore:rules,firestore:indexes   # from root
cd mnd_customer; firebase deploy --only hosting:web                  # mnd.lk, after build_web
cd mnd_customer; firebase deploy --only hosting:legal                # store/legal_hosting
```
- Root `firebase.json` has no hosting, so run hosting deploys inside the app folder. After a web build, confirm the Maps key is in `build/web/main.dart.js`.
- `hosting:admin` in HANDOFF.md and `mnd_shop/README.md` matches no configured target. `mnd_web/firebase.json` is a separate hosting config; ask before deploying admin.
- Workflows under `mnd_web/.github/` are not at the repo root, so GitHub does not run them.

## Conventions
- Dart: feature-first with `data / domain / presentation`; Riverpod providers.
- `mnd_customer` lints require `package:` imports, single quotes, no `print`. Rider and shop use default flutter_lints.
- Money-sensitive writes (pricing, coupons, wallet/ledger, ratings, refunds, settlements) are server-only.
- Functions: pure logic in `*Logic.ts` or small modules with a matching `*.test.ts`.
- On schema changes keep `firebase_collections.dart`, rules, indexes and `DATABASE.md` in sync.
- Commits: `area: short message` (`customer:`, `riders:`, `functions:`). Stage only your files (never `git add -A`). Push to `main`; red CI = do not deploy.

## Gotchas
- Omitting the Dart defines drops route lines silently while map tiles still render.
- dart2js truncates bitwise `~` / `<<` to 32-bit; only the Chrome test run catches it. `build_web.ps1 -Wasm` is broken.
- Google Fonts runtime fetch is disabled: bundle new TTFs in `mnd_customer/google_fonts/`.
- Emulators: set `MAPS_API_MOCK=true`; a fake `GOOGLE_MAPS_KEY` env var does not override `functions/.env` and real requests are billed.
- A linked vendor's store id can differ from the auth uid.
- A rules change that blocks a client write must ship after the app version that stops doing it.
- `functions/package.json` pins Node 22; CI and HANDOFF.md say 20.
- Not in git: `dart_defines.json`, `local.properties`, `key.properties`, keystores, `functions/.env`, `.secret.local`. Never commit or print secrets.
- CI covers only `functions` and `mnd_customer`.
- Root screenshots and logs are stray artefacts, not source.

## Read next
- `HANDOFF.md` (map, function list, order/ride lifecycles; dated 2026-12-03, its "uncommitted work" section may be stale)
- `DATABASE.md` (Firestore schema), `CONTRIBUTING.md` (deploy checklist)
