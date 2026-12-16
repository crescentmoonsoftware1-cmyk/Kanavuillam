# Kanavu Illam — Release & Store Launch Checklist

> **Note:** All Phase 1 codebase changes are saved **locally** and have not been pushed to GitHub or deployed to Railway.  
> **Store Independence:** **Phase 3 (Google Play Store)** and **Phase 4 (Apple App Store)** are completely independent of each other—you can release on either store first. Both share **Phase 2 (Backend & Supabase)** and your public compliance URLs (`/privacy-policy`, `/terms`, `/delete-account`).

---

## Phase 1: Local Codebase & Security Fixes (Completed Locally)

- [x] **Remove production auth & payment bypasses**
  - Removed `playstore_reviewer_bypass_token` and `playstore_reviewer_bypass_refresh_token` from `backend/server.js` and `frontend/lib/screens/auth_screen.dart`.
  - Removed client-side promo/email bypasses (`REVIEW100`, `FREE100`, `GOOGLE`, `TEST`, `playstore`/`reviewer` email checks) from `frontend/lib/screens/secure_payment_screen.dart`.
  - Added server-side promo validation (`POST /api/payment/validate-promo`) and server-side `REVIEWER_USER_ID` / promo redemption in `POST /api/payment/create-order`, backed by `promo_codes` and `promo_redemptions` tables in `database/schema.sql`.
- [x] **Fix leftover prototype compatibility issues**
  - Locked down `GET /api/projects` to require `authenticateToken` and removed the `req.query.email` fallback (`backend/server.js`, `frontend/lib/services/api_service.dart`).
  - Removed duplicate `_vastu` / `_cost` / `_elevation` / `_structural` / `_visual` storage inside `model_data` (`backend/server.js`).
  - Removed the broken `GET /api/auth/google` web OAuth stub (`backend/server.js`).
  - Removed hardcoded reviewer sample plans (`_defaultDemoPlans` / `isReviewer`) from `frontend/lib/screens/history_screen.dart`.
- [x] **Fix local development defaults**
  - Switched `ApiService.useLocalBackend` in `frontend/lib/services/api_service.dart` to `bool.fromEnvironment('USE_LOCAL_BACKEND', defaultValue: false)` (defaults to `https://api.kanavuillam.in/api` for release builds; use `--dart-define=USE_LOCAL_BACKEND=true` for local dev).
  - Removed `tls: { rejectUnauthorized: false }` from Nodemailer SMTP config (`backend/server.js`).
  - Removed hardcoded Discord webhook fallback URLs and tightened rate-limiting on `POST /api/alerts/crash` (`backend/server.js`).
- [x] **Fix XSS, account deletion bug, schema & backend tests**
  - Sanitized `order_id` in `/payment-success` against reflected XSS (`backend/server.js`).
  - Fixed `history` table column typo (`email` → `user_email`) in `POST /api/auth/delete-account` (`backend/server.js`).
  - Merged `feedback` table & RLS policies into `database/schema.sql`.
  - Added automated backend tests in `backend/test_api.js` (`npm --prefix backend test` — **9/9 passing**).
- [x] **Add iOS App Store support (without affecting Android)**
  - Added Apple StoreKit (`in_app_purchase`) and `sign_in_with_apple` to `frontend/pubspec.yaml`.
  - Added platform-branched StoreKit checkout with live App Store pricing (₹599/₹600 tier) on iOS while keeping Android on Razorpay ₹500 (`frontend/lib/screens/secure_payment_screen.dart`).
  - Added **Continue with Apple** button on iOS alongside Google Sign-In (`frontend/lib/screens/auth_screen.dart`, `POST /api/auth/apple/token` in `backend/server.js`).
  - Added Apple receipt verification endpoint `POST /api/payment/verify-apple` (`backend/server.js`, `frontend/lib/services/api_service.dart`).
  - Added Camera & Photo Library usage descriptions to `frontend/ios/Runner/Info.plist`.
  - Updated Terms & Conditions pricing wording in `backend/server.js` (`/terms`) and `web/terms.html`.

---

## Phase 2: Database & Live Backend Deployment *(Shared by Both Stores)*

- [ ] **Update Supabase database schema**
  - Run the new sections of `database/schema.sql` (`promo_codes`, `promo_redemptions`, and `feedback` tables + RLS policies) in the Supabase SQL Editor.
- [ ] **Set up the Store Reviewer & QA Promo Codes**
  - Create a real reviewer account in Supabase Auth (e.g., `playstore@kanavuillam.com` with a strong password).
  - Copy that user's UUID into `REVIEWER_USER_ID` in your backend environment variables so the reviewer automatically receives server-side free unlocks.
  - Optionally seed 1–2 real sample projects under that reviewer's `user_id` so the History tab is pre-populated.
  - For QA testers, insert time-limited / usage-capped rows into `promo_codes` in Supabase (disable anytime via `is_active = false`).
- [ ] **Rotate secrets & configure production environment variables**
  - Rotate the two previously hardcoded Discord webhooks in Discord and set `DISCORD_ERROR_WEBHOOK_URL` and `DISCORD_PAYMENT_WEBHOOK_URL` in `.env` / Railway.
  - Verify live `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET`, `SMTP_*`, and `NODE_ENV=production`.
  - Set `APPLE_SHARED_SECRET` (from App Store Connect) when configuring iOS IAP.
- [ ] **Deploy updated backend**
  - Push and deploy the updated backend to Railway / Render when ready, and verify `/api/health`, `/privacy-policy`, `/terms`, and `/delete-account` over HTTPS.

---

## Phase 3: Google Play Store (Android) Release

- [ ] **Verify Android signing & version**
  - Confirm `frontend/android/key.properties` and your release `.jks` keystore are present (otherwise `build.gradle.kts` falls back to the debug keystore, which Play Console rejects).
  - Bump `version: 1.0.0+4` in `frontend/pubspec.yaml` (e.g., `1.0.0+5`).
- [ ] **Build & test the App Bundle**
  - Run `flutter analyze` and `flutter build appbundle --release`.
  - Test the release build end-to-end against `https://api.kanavuillam.in/api` (login, upload, Vastu/Cost, promo/Razorpay, PDF download, account deletion).
- [ ] **Submit in Google Play Console**
  - Upload the `.aab` to Internal / Closed Testing (or Production).
  - Add the Supabase reviewer email & password under **App Access**.
  - Confirm **Data Safety**, **Privacy Policy** (`/privacy-policy`), **Account Deletion** (`/delete-account`), and store assets (`play_store_assets/`).

---



## Phase 4: Apple App Store (iOS) Setup & Release

### App Store Connect & Apple Developer Portal
- [ ] **Paid Apps Agreement, Tax & Banking**
  - In **App Store Connect → Business**, sign the **Paid Apps Agreement** and complete **Tax** (W-8BEN / W-8BEN-E) and **Indian Bank** details so StoreKit activates.
- [ ] **Register iOS Bundle ID & Capabilities**
  - In **developer.apple.com → Identifiers**, register your Bundle ID (`in.kanavuillam.app`) and enable **In-App Purchase** and **Sign in with Apple**.
- [ ] **Create App Record**
  - In **App Store Connect → Apps → "+" → New App**, create **Kanavu Illam** for **iOS** linked to your Bundle ID and SKU.
- [ ] **Create Consumable In-App Purchase Product**
  - Under **Monetization → In-App Purchases**, create a **Consumable** product with ID `in.kanavuillam.app.report_unlock_600` at the **₹599 / ₹600** India price tier.
- [ ] **Create Sandbox Tester Account**
  - Under **Users and Access → Sandbox → Testers**, create a dedicated test Apple ID (region: India) for free StoreKit testing on a real iPhone.

### Mac / Xcode Build, Testing & Submission
- [ ] **Install packages & verify Xcode project**
  - On a Mac with Xcode, run `flutter pub get` and `pod install` inside `frontend/ios`.
  - In **Xcode → Runner → Signing & Capabilities**, enable **In-App Purchase** and **Sign in with Apple**, and verify App Icons + Google Sign-In `GIDClientID` / URL scheme in `Info.plist`.
- [ ] **Test on real iPhone / TestFlight**
  - Test **Sign in with Apple**, **Google Sign-In**, camera/photo upload, and the **Sandbox In-App Purchase** flow on a real iPhone.
- [ ] **Archive & Submit**
  - Run `flutter build ipa --release`, upload via Xcode / Transporter to App Store Connect, enter your reviewer credentials in **App Review Information**, and submit for review.

---

## Optional / Post-Launch Improvements

- [ ] Replace LLM-generated material rates in `backend/server.js` (`fetchLiveMarketPrices` / `/api/material/search`) with deterministic catalog/API pricing.
- [ ] Move Python CV pipeline (`processor.py`) to a persistent worker to avoid per-request cold starts and OOM risk on low-RAM tiers.
- [ ] Stop `backend/processor.py` from writing `debug_error.txt` to disk on exceptions (log to `stderr` instead).
- [ ] Consolidate duplicate Dockerfiles (`Dockerfile` vs `backend/Dockerfile`) and clean up large local workspace artifacts (`projects_rows.csv`, `.EasyOCR/`, `.ultralytics/`, `.mp4` files, redundant `database/feedback_schema.sql`).
