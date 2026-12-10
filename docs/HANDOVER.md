# CCG — Card Centering & Grading · developer handover

Branch: **`ccg-v1`** (this is the latest code; `main` is the old snapshot and is untouched).

| Folder | What it is |
|---|---|
| `app/` | Flutter app (Android + iOS). |
| `backend/` | Node.js + Express + MongoDB API. |
| `docs/` | This note and the old Android handover PDF. |

The old LogicGo repos had hidden malware (Card Centring `routes/auth.route.js`, Center Grade
`.vscode/tasks.json`). This repo was rebuilt from clean snapshots: none of it is here.

---

## 1. App

### Build
1. Flutter **3.44.9** (newer Flutter needs a Gradle 9 / AGP upgrade first).
2. Copy `app/env.example.json` to `app/env.json` and fill in the keys (ask Ved). `env.json` is gitignored.
   - `XIMILAR_API_KEY` — AI grading (Ximilar card grader).
   - `PRICECHARTING_API_KEY` — card prices.
   - `API_BASE_URL` — our server, e.g. `http://143.244.141.17:8090/api/v1`.
   - `HF_*` — only used by the old manual-grading code (not used by the new screens).
3. Android: `flutter build apk --release --dart-define-from-file=env.json`
4. iOS (Mac): `cd ios && pod install`, then `flutter build ipa --dart-define-from-file=env.json`.
   **iOS is not set up for the new Firebase project yet** (see "Still to do").

The private LogicGo package `logic_go_network` was replaced by a small local package with the same API:
`app/packages/logic_go_network`.

### Code layout (important)
The app was rebuilt. **All new screens and logic live in `app/lib/ccg/`**, started from `app/lib/main.dart`.

```
lib/main.dart            Firebase, Crashlytics, session, RevenueCat, GetMaterialApp
lib/ccg/core/
  theme.dart             colours (C), text styles (T), ThemeData — white & blue, light only
  session.dart           SharedPreferences: token, user, onboarding, guest scans (3), 7-day trial, Pro flag
  api.dart               our server (auth, cards, folders, profile, support) — throws ApiError
  grading.dart           Ximilar grading of one side + PSA/BGS/CGC/SGC estimates (centering caps × AI grade)
  prices.dart            PriceCharting search/product (trading cards only)
  purchases.dart         RevenueCat (Pro entitlement, plans, buy, restore)
  auth.dart              Google / Apple sign-in via Firebase → server verifies the Firebase ID token
  store.dart             shared list of the user's cards and folders (ChangeNotifier)
  models.dart            AppUser, CenterSplit, SideGrade, Estimates, PriceInfo, CardItem, Folder
lib/ccg/ui/
  start.dart             onboarding (3 slides) → Shell
  auth.dart              sign-in screen (Google; Apple on iOS)
  shell.dart             bottom nav: Home · Collection · [Scan] · Prices · Profile
  scan_flow.dart         scan gate (guest/trial/Pro) → tips → front → back (grading runs in background) → result
  result.dart            grade, company estimates, condition, centering, price link, save
  card_detail.dart       saved card: photos, rename, favourite, folders, share, delete, "worth grading?"
  collection.dart        grid, search, sort, favourites, folders
  prices.dart            price search, price-by-grade page, card picker
  profile.dart           account, plan, support form, legal, sign out, delete account
  paywall.dart           RevenueCat plans
  grade_widgets.dart, kit.dart, art.dart   shared UI pieces
```

**Reused from the old app:** only the camera/auto-crop engine in
`lib/pages/dashboard/pages/cardscanning/` (CardScannerPage, PerspectiveCapturePipeline, OpenCV via dartcv4)
and its controller `lib/controllers/dashboardcontrollers/card_scanner_controller.dart`.
That is why `flutter_screenutil`, GetX translations and `lib/apptheme/*` are still wired in `main.dart`.

**Everything else under `lib/` outside `lib/ccg/` is the old app and is no longer used.**
It is kept so nothing the scanner needs breaks. `flutter analyze` shows errors in some of those old files
(e.g. `subActive` in `inapppurchase/revenue_cat_purchase_service.dart`) — they are not compiled into the app.
A good first cleanup task is deleting the unused old folders carefully (check imports from `cardscanning/` first).

### Key behaviour
- Guests get 3 free scans (counted only when a grade is produced). Signed-in users get 7 days unlimited
  (from the account's `createdAt`), then need CCG Pro (RevenueCat entitlement).
- Grading: each side photo → Ximilar `card-grader/v2/grade`. Headline grade = 80% front + 20% back.
- Company estimates are computed in the app (`Grader.estimate`), clearly labelled as estimates.
- Prices: user links the scanned card to a PriceCharting product; saved with the card.
- Email sign-up is **hidden** in the app until the server has a working email (SMTP) account.

### Firebase
New project **`ccg-card-grading`** (Google account greenhornet4971@gmail.com, Spark/free plan).
Android app `com.center.grade` is registered; Google sign-in is on.
Only the **test build's SHA-1** (`5E:D0:5A:F1:…:7A:AD`, a debug key) is added. **Add the release/upload
key SHA-1 and the Play App Signing SHA-1** before releasing, or Google sign-in will fail in the store build.

---

## 2. Backend

### Run locally
1. `cd backend && npm install`
2. Copy `.env.example` to `.env` and fill it in.
3. `npm start` (port from `PORT`).

### Settings that matter
| Variable | Notes |
|---|---|
| `MONGODB_URL` | MongoDB Atlas, project "CCG", cluster `ccg-cluster` (free tier, Mumbai). |
| `JWT_SECRET_KEY` | Random secret for login tokens. |
| `FIREBASE_PROJECT_ID` | `ccg-card-grading` — needed to verify Google/Apple sign-in tokens. |
| `FIREBASE_SERVICE_ACCOUNT_JSON` | Optional. Only if Firebase Admin features beyond token checks are needed. |
| `SERVER_URL` | Public base URL; used to build photo links. |
| `UPLOAD_DIR` | Optional. Where photos are stored when Spaces keys are not set (default `../uploads`). |
| `DIGITAL_OCEAN_SPACES_*` | Optional. If set (not `not_set`), photos go to Spaces instead of local disk. |
| `SMTP_*`, `EMAIL_FROM` | Needed for email sign-up codes and password reset. **Not set yet.** |
| `SUPPORT_EMAIL`, `SUPPORT_PASSWORD` | Optional. Support tickets are always saved in the DB; email is a bonus. |
| `PRICECHARTING_API_KEY` | Used by the old price endpoint. |

### Changes from the old backend
- **Security fix:** `/auth/google-login` and `/auth/apple-login` now verify a Firebase ID token
  (`firebase/config.firebase.js → verifyFirebaseToken`). The old code trusted any email in the request.
- Login responses now include `createdAt` (needed for the 7-day trial).
- Photos are saved to local disk and served at `/uploads/...` when Spaces keys are not set.
- `/legal/privacy` and `/legal/terms` pages (`backend/legal/*.html`). **Ved must review the wording.**
- Support requests are saved even if the support email is not configured.
- `/calculate-card-grade/check` accepts guests; history only saved when logged in.
- New: `GET /card-detect/stats`, `GET /card-detect/usage`.
- No secrets in code (Firebase key, PriceCharting key moved to env).

### Live server
- DigitalOcean droplet **143.244.141.17** (1 GB, Bangalore), shared with Ved's other sites
  (Tharkoo, Mitra, Shillong Teer, jewellery site) — be careful.
- Code: `/opt/ccg` (git clone of this branch). Settings: `/opt/ccg/backend/.env` (not in git).
  Photos: `/opt/ccg/uploads`.
- Process: pm2 app **`ccg-backend`**, port **8090** (opened in ufw). Deploy:
  `cd /opt/ccg && git pull origin ccg-v1 && cd backend && npm install --omit=dev && pm2 restart ccg-backend --update-env`
- Server is plain HTTP on an IP. **Put it behind a domain + HTTPS (nginx + Let's Encrypt) before launch**,
  then change `API_BASE_URL` in the app.
- The droplet is low on memory (~180 MB free) and disk (~89% used).

---

## 3. Still to do before launch
1. HTTPS + domain for the API (see above).
2. Add release + Play App Signing SHA-1 to Firebase; register the iOS app in Firebase and replace
   `ios/Runner/GoogleService-Info.plist` and the iOS block in `lib/firebase_options.dart`.
3. Email (SMTP) for the server, then re-enable email sign-up in the app.
4. Play Console: rename the subscription product (still "CenterGrade"), add a yearly plan if wanted,
   and make sure any "free trial" wording matches the store offer. Check the RevenueCat offering.
5. Ved to review `/legal/privacy` and `/legal/terms`.
6. Rotate old keys that were exposed in the old repos (Firebase service account, Hugging Face,
   PriceCharting, Ximilar) and move to new ones.
7. Restyle the camera screen (`cardscanning/card_scanner_page.dart`) to the new look.
8. Delete unused old code outside `lib/ccg/` (see above).
9. App package name is still `com.center.grade` (tied to the existing Play listing and RevenueCat).

## Tests
- `app/packages/logic_go_network`: `flutter test` (5 tests).
- New app was tested on a real Android phone (OnePlus Nord, Android 12): onboarding, Google sign-in,
  trial, home, real card scan → grade, prices search, collection, profile.
