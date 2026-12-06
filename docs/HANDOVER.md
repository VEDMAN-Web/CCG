# CCG — Card Centering & Grading · handover

Branch: `ccg-v1` (main is untouched until Ved approves).

## What's in this repo

| Folder | What it is |
|---|---|
| `app/` | Flutter app (Android + iOS). Cleaned copy of the old Center Grade app, rebranded CCG. |
| `backend/` | Node.js + Express + MongoDB API. Cleaned copy of the old `card_centring` backend. |
| `docs/` | This note and the old Android handover PDF. |

Both were rebuilt from clean snapshots. The old GitHub repos had hidden malware
(Card Centring `routes/auth.route.js`, Center Grade `.vscode/tasks.json`): none of it is here.

## Build the app

1. Flutter **3.44.9** (newer Flutter needs a Gradle/AGP upgrade first).
2. Copy `app/env.example.json` to `app/env.json` and fill in the keys (ask Ved). `env.json` is gitignored.
3. Android: `flutter build apk --release --dart-define-from-file=env.json`
4. iOS (on a Mac): `cd ios && pod install`, then `flutter build ipa --dart-define-from-file=env.json`

The old private package `logic_go_network` (LogicGo Bitbucket) was replaced by a small local
package with the same API: `app/packages/logic_go_network`.

## Run the backend

1. `cd backend && npm install`
2. Copy `.env.example` to `.env` and fill it in. `FIREBASE_SERVICE_ACCOUNT_JSON` holds the Firebase
   service-account JSON on one line (it used to be hard-coded in `firebase/config.firebase.js`).
3. `npm start`

New endpoints: `GET /api/v1/card-detect/stats` (collection summary) and `GET /api/v1/card-detect/usage` (scans this month).

## What changed in the app (v1)

- Name CCG, new logo and launcher icon, white + blue theme (`lib/apptheme/app_colors.dart`), dark mode navy.
- Fonts: Space Grotesk (headings), IBM Plex Sans (text), JetBrains Mono (numbers).
- Bottom menu: Home · Collection · Scan · Prices · Profile. The side drawer is no longer opened; Log out moved to Profile.
- Home: new scan card with animated scan line and clear "Start scan" button.
- Result: ratios shown with bars and a centre marker; segmented Front/Back tabs.
- Collection: summary card (cards, est. PSA 10s, est. value, grade mix) from the new `/stats` endpoint; hidden if the server doesn't have it yet.
- Guest mode: 3 free scans without an account (`useGuestScan` in `lib/apptheme/app_utils.dart`); saving to Collection asks to sign in. Backend `/calculate-card-grade/check` accepts guests (`optionalToken`), history saved for signed-in users only.
- Pro screen: buys the selected plan; a yearly plan appears automatically when RevenueCat's current offering has an annual package. Removed the false "Save 25%" and "No credit card" claims.
- Removed copyrighted Pokémon card images (sign-in, onboarding, placeholder) and replaced them with an original card graphic.
- API keys moved out of code into `env.json` (Ximilar, PriceCharting, Hugging Face, API base URL).

## Tests

- `cd app/packages/logic_go_network && dart test` (network layer: 5 tests).

## Still to do before launch

1. **Rotate every key.** The Firebase service-account key, Ximilar, PriceCharting and Hugging Face tokens were in the old code and old git history.
2. **Accounts.** Make sure the Play Console / App Store listing, Firebase, RevenueCat and the Hugging Face card-detection Space belong to SparkBeta, not LogicGo.
3. **HTTPS for the backend.** The API still runs on plain `http://139.59.67.2:8090`. Put it behind a domain with HTTPS, then set `API_BASE_URL` in `env.json`.
4. **Release signing.** Android release builds still use the debug key (`android/app/build.gradle.kts`).
5. **AdMob.** Replace Google's test ad IDs with real ones.
6. **Free plan rule.** Guests: 3 scans. Signed-in users: 7 days free, then the paywall. The backend `/usage` endpoint is ready if you later want "3 scans a month" instead.
7. **Yearly plan:** create the yearly product in Play Console / App Store Connect and add it as the annual package in RevenueCat's current offering. No app change needed.
8. **Translations:** the new English wording (guest button, Pro screen) still needs updating in Spanish, Japanese and Chinese.
9. **iOS build** on a Mac, then test on a real iPhone.
10. Test the scanner on real Android phones with real cards.
