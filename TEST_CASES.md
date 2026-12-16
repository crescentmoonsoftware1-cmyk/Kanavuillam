# Kanavu Illam — Manual & QA Test Cases

Use this checklist on real Android & iOS devices before submitting to Google Play Store and Apple App Store.

---

## 1. Authentication, Session & Account Deletion

| ID | Category | Test Case | Steps | Expected Result | Status |
|---|---|---|---|---|---|
| TC-01 | Smoke / Auth | Sign up with Email | Enter Name, Email, Password, accept Terms & Privacy, tap Sign Up | Account created, user enters Home screen | [ ] |
| TC-02 | Negative | Sign up without accepting Terms | Leave Terms checkbox unchecked and tap Sign Up | Blocked with error snackbar | [ ] |
| TC-03 | Functional | Login & Session Persistence | Login, close app completely, reopen app | User stays logged in without re-entering password | [ ] |
| TC-04 | Functional | Forgot Password | Tap Forgot Password, enter email, open reset link | Reset email arrives and new password works | [ ] |
| TC-05 | Auth (Android) | Google Sign-In | Tap Continue with Google and select account | Logs in and loads user profile/history | [ ] |
| TC-06 | Auth (iOS) | Sign in with Apple | Tap Continue with Apple on iPhone | Logs in cleanly and loads Home screen | [ ] |
| TC-07 | Compliance | In-App Account Deletion | Profile → Delete Account → confirm | Account & projects deleted; user cannot log back in | [ ] |
| TC-08 | Compliance | Web Account Deletion | Open `/delete-account` in browser, enter email + password | Account deleted and success message shown | [ ] |

---

## 2. Upload, Permissions & Image Validation

| ID | Category | Test Case | Steps | Expected Result | Status |
|---|---|---|---|---|---|
| TC-09 | Permissions | Camera Permission Denied & Retry | Deny camera permission, then tap Camera upload | App handles denial gracefully without crashing | [ ] |
| TC-10 | Negative | Irrelevant Camera Photo | Take photo of desk/wall/selfie using Camera | Rejected with message asking for a valid 2D floor plan | [ ] |
| TC-11 | Negative | Irrelevant Gallery Photo | Pick a regular photo/screenshot from Gallery | Rejected before server upload | [ ] |
| TC-12 | Functional | Valid 2D Floor Plan Upload | Upload clear 2D floor plan (Ground, optional 1st/2nd floor) | Proceeds to Direction selection & analysis | [ ] |
| TC-13 | Interruption | Screen Wake-Lock During Analysis | Start analysis and wait 2–3 minutes without touching screen | Screen stays awake until analysis finishes | [ ] |

---

## 3. Navigation, UI/UX & Localization

| ID | Category | Test Case | Steps | Expected Result | Status |
|---|---|---|---|---|---|
| TC-14 | UI/UX | Bottom Nav Bar vs System Buttons | Test on Android phone with 3-button navigation enabled | App bottom nav bar does not overlap system buttons | [ ] |
| TC-15 | UI/UX | No Accidental Side Drawer | Swipe from left edge to right on Home/History/Profile | No empty side drawer opens | [ ] |
| TC-16 | Localization | Tamil / English Switching | Switch language to Tamil, open Vastu, Cost, Structural, Profile | All labels and Vastu report sections render in Tamil; switch back to English works | [ ] |
| TC-17 | UI/UX | Dark / Light Mode | Toggle Dark/Light mode in Profile | All screens remain readable with no hidden text | [ ] |
| TC-18 | History | Real User History | Open History tab on a fresh account and after 1 upload | Fresh account shows empty state (no fake 6 demo cards); uploaded plan appears after analysis | [ ] |

---

## 4. Payments, Promo Codes & PDF Fulfillment

| ID | Category | Test Case | Steps | Expected Result | Status |
|---|---|---|---|---|---|
| TC-19 | Negative | Invalid Promo Code (Android) | Enter `TEST` or `FREE100` in promo dialog | Server rejects with invalid promo error | [ ] |
| TC-20 | Functional | Valid Promo Code (Android) | Enter active QA promo code from Supabase `promo_codes` | Discount applies, unlocks report, records `payments` row | [ ] |
| TC-21 | Payment (Android) | Razorpay Checkout | Tap Proceed to Pay (₹500) and complete/cancel test payment | Success unlocks PDF; cancel returns cleanly without crash | [ ] |
| TC-22 | Payment (iOS) | Apple StoreKit IAP (Sandbox) | On iPhone with Sandbox Tester, verify dynamic price (~₹599/₹600) and purchase | Purchase verifies via `/api/payment/verify-apple` and unlocks PDF | [ ] |
| TC-23 | Functional | PDF Generation & Download | Tap Download Report on Download screen | Printable PDF generates, saves/opens, and marks project delivered | [ ] |

---

## 5. Network, Interruptions & Feedback

| ID | Category | Test Case | Steps | Expected Result | Status |
|---|---|---|---|---|---|
| TC-24 | Network | Offline / Airplane Mode | Turn off internet and tap Upload or History | Shows clean network error message, no app crash | [ ] |
| TC-25 | Interruption | Background / Phone Call Mid-Flow | Minimize app or receive a call while on results screen | App resumes smoothly without losing current state | [ ] |
| TC-26 | Feedback | Submit Rating & Comment | Profile → Feedback → submit 5-star rating & comment | Saved in Supabase `feedback` table and email/Discord alert received | [ ] |
