# Albert: Personal Trainer — Privacy Policy & Account Deletion Webpage Specification (For Base44 / Lovable)

Build a production-ready, public **Privacy Policy & Account Deletion** webpage (or routes `/privacy` and `/delete-account`) for the mobile app **Albert: Personal Trainer**, developed by **Compasso Tech**.

This webpage will be submitted directly to **Google Play Console** for two mandatory compliance fields:
1. **Privacy Policy URL** (`/privacy`)
2. **Account & Data Deletion URL** (`/delete-account` or `/privacy#delete-account`)

Follow every technical, legal, and visual constraint below strictly. **Do not invent features, permissions, cookies, payment processors, or trackers that are not listed here**, because Google Play reviewers cross-check the Privacy Policy text against the app's declared **Data Safety** form and Android manifest.

---

## 1. App & Legal Entity Identity

- **App Name:** `Albert: Personal Trainer`
- **Android Package ID:** `com.compasso.tech.albert`
- **Developer / Data Controller:** `Compasso Tech` (Brazil)
- **Applicable Frameworks:** Brazilian General Data Protection Law (**LGPD** — Lei nº 13.709/2018), Google Play User Data & Generative AI Policies, and international privacy principles (**GDPR / CCPA** transparency, access, and deletion rights).
- **Support & Data Protection Contact Email:** `igorart1210@gmail.com` *(store this in a single `CONTACT_EMAIL` constant at the top of the code so it can be updated easily)*.
- **Effective / Last Updated Date:** Display clearly at the top (e.g., `December 2026`).

---

## 2. Bilingual Requirement (Portuguese-First + English Toggle)

- Include an instant **Language Switcher (`PT-BR` | `EN`)** in the top header (defaulting to **Português (Brasil)**, or auto-detecting browser locale between `pt` and `en`).
- Both languages must contain the complete, legally equivalent policy, health/AI disclaimer, and step-by-step account deletion instructions — not an abbreviated summary.

---

## 3. Exact Technical & Data Constraints of Albert v1.0.0

### 3.1 Operating Modes (Guest Offline Mode vs. Optional Google Sign-In)
1. **Guest / Offline Mode (No Account Required):**
   - Users can complete onboarding, generate a starter workout split locally, create routines, log workout sessions, and track progress **without creating an account**.
   - In Guest Mode, 100% of user data is stored exclusively on the user's device (local Hive database). **No personal data is transmitted to Compasso Tech servers or AI models**, and Coach Albert AI chat remains disabled until the user signs in.
2. **Authenticated Mode (Optional Google Sign-In):**
   - Users may optionally sign in with Google (via **Firebase Authentication**) to back up and synchronize workouts across devices and unlock **Coach Albert** personalized consultations.

### 3.2 Exact Data Collected (When Signed In or Provided by User)
Only the following data categories exist in Albert:

| Category | Specific Fields | Storage Location | Purpose |
| :--- | :--- | :--- | :--- |
| **Account Identifiers** *(Optional — Google Sign-In only)* | Firebase User ID (`uid`), display name, email address, Google profile photo URL | Firebase Authentication & Cloud Firestore (`users/{uid}`) | Account authentication and cross-device workout sync |
| **Body & Profile Preferences** *(Optional / User-entered)* | Height, weight, optional date of birth (used locally/contextually for age), custom emoji avatar, unit system (`kg/cm` vs `lb/in`), app language (`pt`/`en`), theme & text size | Local device storage + Cloud Firestore (`users/{uid}`) when signed in | Personalizing display units, profile, and training context |
| **Onboarding & Physical Sensitivities** *(User-entered)* | Fitness goal (hypertrophy, strength, weight loss, or sport preparation), experience level, days/week, session duration, training environment, optional self-reported joint sensitivities/discomforts (e.g., knee, shoulder, lower back) + free-text note, and health disclaimer acceptance timestamp (`disclaimerAcceptedAt`) | Local device storage + Cloud Firestore (`users/{uid}/onboarding`) when signed in | Adapting starter workout splits and suggesting joint-friendly exercise swaps |
| **Workout & Progress Data** *(User-generated)* | Custom routines, exercises, sets, reps, weights, biset pairings, workout session timestamps & elapsed duration, Lifter Level, XP, and day streaks | Local device storage + Cloud Firestore (`users/{uid}/routines`, `sessions`, `workouts`, `progress`) when signed in | Core workout logging, session recovery, and progress charts |
| **Coach Albert AI Prompts & Quota** *(Signed-in users only)* | User training questions sent to Coach Albert, active routine/onboarding context attached to the prompt, and weekly usage counter (`weeklyCount`, `windowStartAt` — limit of 3 custom AI consultations/week). *Note: Chat history and cached answers are stored locally on the device; only the active prompt context is sent to Gemini.* | Local device storage (chat history & cache) + Cloud Firestore (`users/{uid}/coach` for quota counter) + Firebase AI Logic (Google Gemini) | Generating contextualized educational training guidance |
| **AI Safety Reports** *(Optional — User-triggered)* | If a user flags an AI message: `uid`, report reason, optional note, the reported AI message text, and timestamp | Cloud Firestore (`coach_reports/{reportId}`) | Reviewing and improving AI response safety (Google Play AI compliance) |

### 3.3 Device Permissions & Strict Negative Constraints (DO NOT VIOLATE)
- **Single Android Permission:** Albert requests **only** `android.permission.INTERNET` (for optional Google Sign-In, Firestore sync, and Coach Albert calls).
- **Explicitly state what Albert DOES NOT collect or access:**
  - **NO** advertising SDKs, third-party ad networks, marketing pixels, or cross-app tracking.
  - **NO** sale, rental, or sharing of personal or health/fitness data with data brokers or advertisers.
  - **NO** GPS / precise or background location tracking.
  - **NO** access to camera, microphone, photo gallery, contacts, SMS, call logs, or files.
  - **NO** background reading of hardware body sensors, smartwatches, Health Connect, or Google Fit in v1.0.0.
  - **NO** payment card collection or in-app billing in v1.0.0 (100% free release).

### 3.4 Third-Party Service Providers (Subprocessors)
Albert relies exclusively on **Google Cloud / Firebase** infrastructure:
1. **Google Sign-In & Firebase Authentication** — Secure OAuth authentication.
2. **Google Cloud Firestore** — Encrypted-in-transit (HTTPS/TLS) and encrypted-at-rest cloud database, isolated per user via strict owner-only security rules (`request.auth.uid == uid`).
3. **Firebase App Check & Google Play Integrity API** — Verifies that requests originate from the genuine Albert app on an authentic Android device to prevent quota/API abuse.
4. **Firebase AI Logic (Google Gemini API)** — Processes user training prompts and routine context to generate educational Coach Albert responses.

---

## 4. Mandatory Google Play Account & Data Deletion Section (`#delete-account` / `/delete-account`)

Google Play requires a prominent, directly linkable **Account & Data Deletion** section (or dedicated `/delete-account` page linked from the header and policy) covering **both** in-app instant deletion and web/email deletion without reinstalling the app:

1. **Method A — Instant In-App Deletion (Recommended):**
   - Open **Albert → Profile (Perfil) → Settings (Ajustes) → Danger Zone (Zona de Perigo) → Delete account & data (Excluir conta e dados)** and confirm (Google re-authentication may be requested for security).
   - **Effect (Immediate):** Permanently deletes the root `users/{uid}` profile document and all subcollections (`routines`, `sessions`, `workouts`, `progress`, `onboarding`, `coach`) from Cloud Firestore, wipes local on-device Hive storage, and deletes the user's Firebase Authentication account.
2. **Method B — Web / Email Deletion Request (Without the App Installed):**
   - Users who have already uninstalled Albert can request full account and cloud data deletion by emailing **`igorart1210@gmail.com`** from their registered Google account email address with the subject **"Delete Albert Account"** / **"Excluir Conta Albert"** (provide a convenient `mailto:` button on the webpage that pre-fills the recipient, subject, and body template!).
   - **SLA / Retention Timeline:** Manual email deletion requests are processed and permanently erased within **7 business days**, with zero residual user profile or workout data retained afterward (anonymous/aggregated security logs or previously submitted `coach_reports` safety flags, if any, are stripped of personal identifiers or deleted upon request).
3. **Partial Data Deletion (Clearing Data Without Deleting the Account):**
   - Users can delete individual workout routines at any time inside the **Workouts** tab, or sign out in **Profile → Sign Out** to clear local cached data from their device while keeping their cloud account intact.

---

## 5. Mandatory Health, Physical Education & AI Disclaimer Section

Include a highlighted callout card in both languages stating clearly:
- **Educational & Self-Tracking Purpose Only:** Albert and Coach Albert provide general educational training information and workout-logging tools.
- **Not Medical or Certified Coaching Advice:** Albert is **not** a medical device and **does not replace** medical evaluation or individualized, in-person supervision from a certified Physical Education professional (**CREF** in Brazil), nutritionist (**CRN**), physiotherapist, or physician.
- **AI Limitations & Safety:** Coach Albert uses generative AI, which can make mistakes. Users should stop any exercise that causes sharp or persistent pain and consult a qualified healthcare or sports professional.

---

## 6. Children's Privacy & User Rights (LGPD / GDPR)

- **Age Restriction:** Albert is intended for general audiences aged **13 and older** (or the minimum age of digital consent in the user's jurisdiction) and does not knowingly collect personal data from children under 13.
- **User Rights (LGPD Art. 18 / GDPR):** Right to confirmation and access, correction of profile data directly in the app, data portability/deletion, revocation of consent, and direct contact with the Data Controller (`Compasso Tech` via `igorart1210@gmail.com`).

---

## 7. Visual & UI Design Guidelines (Match the Albert Brand)

Design the webpage so it feels native to the official **Albert: Personal Trainer** product:
- **Font Family:** `Montserrat` (Google Fonts: weights `400`, `500`, `600`, `700`, `800`).
- **Dark Premium Palette:**
  - Page Background: `#0F0E0E`
  - Card / Section Surface: `#181717`
  - Elevated Surface / Callouts: `#2B2A29`
  - Subtle Borders / Dividers: `#2C2C2E`
  - Primary Text: `#FFFFFF`
  - Secondary / Body Muted Text: `#B8B8BD` and `#8E8E8E`
  - Brand Accent (Highlights, Active Language Pill, Delete Request CTA): `#FF5E3A` (gradient `linear-gradient(135deg, #FF8A50 0%, #FF5E3A 100%)`)
- **Layout Features:**
  - Sticky top header with **Albert: Personal Trainer** title (`by Compasso Tech`), quick anchor links (*Data Collected*, *AI & Privacy*, *Health Disclaimer*, *Delete Account*), and the **`PT-BR` / `EN`** language toggle.
  - Clean "At-a-Glance Privacy Summary" cards at the top (`No Ads or Data Selling`, `Works Offline without Login`, `Encrypted Google Firebase Sync`, `1-Tap Full Account Deletion`).
  - Dedicated `#delete-account` card with a prominent **"Request Account Deletion via Email"** (`mailto:`) button AND step-by-step in-app deletion path so Google Play reviewers can verify compliance immediately.
  - Print-friendly `@media print` fallback.
