# Specification — Workouts Page Guided Tour

- **Status:** Ready for Design & Development
- **Issue:** [GitHub #16 — App tour for Workouts page](https://github.com/IgorArthur/albert/issues/16)
- **Feature Slug:** `workouts-page-tour`
- **Owner:** `compasso-pm`
- **AI / Token Cost Impact:** Zero tokens (100% local deterministic UI & Hive state)

---

## 1. Problem & User Story

### Problem
New users completing onboarding already receive the Home/navigation guided tour (`AppTourController` + `AppTourOverlay`), which points at the Workouts tab from the bottom navigation bar. However, once a user lands on `WorkoutsPage` for the first time, the core routine-management affordances are not obviously self-explanatory—specifically that:
- Tapping the **body** of a routine card opens the editor (exercises, sets, reps, bisets).
- Tapping the **Start session** footer begins a timed session.
- Tapping the **Delete** icon deletes immediately with a 5-second **Undo** snackbar.
- The **Build new routine** CTA creates a new routine (presented differently in empty vs. populated states).

### User Story
> **As a** first-time Albert user (guest or signed in) visiting the Workouts tab,  
> **I want** a brief, skippable spotlight tour highlighting the core Workouts controls relevant to what is currently on screen,  
> **So that** I immediately understand how to create, edit, start, and safely delete routines without trial-and-error.

---

## 2. Scope & Non-Goals

### In Scope
1. **New controller:** `WorkoutsTourController` (`lib/features/tour/presentation/controllers/workouts_tour_controller.dart`) following the exact `GetxController` structure and lifecycle of `AppTourController`.
2. **Reuse existing overlay & step model:** Reuse `AppTourStep` and `app_tour_overlay.dart` with **zero duplicate overlay widgets** by introducing a minimal shared controller contract (e.g., `TourOverlayController` implemented by both `AppTourController` and `WorkoutsTourController`).
3. **Independent Hive persistence:** Track completion independently in `boxAuth` using key `'workoutsTourCompleted'` (`bool`). Never read/overwrite `appTourCompleted` or `appTourPending` for persistence.
4. **First-visit trigger with non-interference guards:** Auto-trigger once on first visit to `WorkoutsPage` without interfering with an active Home tour or a pending routine edit sheet.
5. **Empty-state and populated-state safety:** Highlight only mounted controls for the current library state, with separate `GlobalKey`s per branch and safe null-context fallback.
6. **100% bilingual copy (`en_US` & `pt_BR`):** Add all new step title/body keys to `lib/features/utils/l10n/app_translations.dart` matching Albert's warm 1-on-1 personal trainer voice and keeping `release_readiness_l10n_test.dart` passing.
7. **Automated tests:** Unit tests for `WorkoutsTourController` and widget tests for `WorkoutsPage` / overlay integration covering first-visit trigger, completion persistence, Home-tour non-interference, and empty-state safety.

### Out of Scope (Non-Goals)
- **No duplicate overlay widget** (must reuse `app_tour_overlay.dart`).
- **No changes to the Profile "Replay app tour" button** or adding a separate "Replay workouts tour" button in Profile (follow-up enhancement if requested).
- **No Firestore sync of `workoutsTourCompleted`** (local-only UX preference in `boxAuth`, matching `appTourCompleted`).
- **No tour inside `AddWorkoutSheet` or `ActiveSessionPage`** (only `WorkoutsPage`).
- **No changes to Home tour steps, copy, or persistence keys** (`appTourCompleted`, `appTourPending`).
- **No analytics events, Firebase calls, or Gemini/AI calls.**
- **No health/AI disclaimer changes** (this tour introduces navigation cues only, no training or medical guidance).

---

## 3. Architecture & Reuse Contract

Currently, `AppTourOverlay` (`lib/features/tour/presentation/widgets/app_tour_overlay.dart`) depends directly on `AppTourController`. To reuse it cleanly without duplicating overlay code:

1. Define a minimal interface (in `app_tour_controller.dart` or a shared file inside `lib/features/tour/presentation/controllers/`):
   ```dart
   abstract interface class TourOverlayController {
     List<AppTourStep> get steps;
     RxInt get currentStepIndex;
     void skip();
     void previous();
     void next();
   }
   ```
2. Update `AppTourController` to `implements TourOverlayController` (no behavioral change to Home tour).
3. Update `AppTourOverlay` constructor parameter from `final AppTourController controller;` to `final TourOverlayController controller;`.
4. Implement `WorkoutsTourController extends GetxController implements TourOverlayController` with:
   - `static WorkoutsTourController get to => Get.find();`
   - `static const completedKey = 'workoutsTourCompleted';` (or private `_completedKey = 'workoutsTourCompleted'`).
   - `bool get hasCompletedTour => boxAuth.get(_completedKey) == true;`
   - `final isActive = false.obs;`
   - `final currentStepIndex = 0.obs;`
   - Separate `GlobalKey`s for empty and populated branches to prevent duplicate-key errors.
5. Register `WorkoutsTourController` in `registerGetxControllers()` (`lib/features/utils/getx/files/getx_controllers.dart`) as `permanent: true`, matching `AppTourController`.

---

## 4. Tour Steps by Library State

`WorkoutsTourController.startIfEligible(BuildContext context, {required bool isEmpty})` (or `start(context, isEmpty: ...)`) selects the active step list based on whether `WorkoutsController.to.routines.isEmpty` at tour start time.

### A. Populated Library State (`routines.isNotEmpty`) — 4 Steps
All keys are attached only to the **first** `WorkoutCard` (`index == 0`) and the bottom dashed CTA.

| # | `GlobalKey` | Target Widget | `isCircle` | Padding / Radius | Title Key |
|---|---|---|---|---|---|
| 1 | `firstRoutineEditKey` | Top InkWell of `WorkoutCard` at `index == 0` | `false` | `4 / 20` | `workouts_tour_edit_title` |
| 2 | `firstRoutineStartKey` | Bottom Start Session InkWell of `WorkoutCard` at `index == 0` | `false` | `4 / 20` | `workouts_tour_start_title` |
| 3 | `firstRoutineDeleteKey` | 48×48 Delete `IconButton` of `WorkoutCard` at `index == 0` | `true` | `4 / 24` | `workouts_tour_delete_title` |
| 4 | `addRoutineKey` | Dashed "Build new routine" button at list footer | `false` | `4 / 16` | `workouts_tour_add_title` |

### B. Empty Library State (`routines.isEmpty`) — 2 Steps
No routine-card steps are queued when the list is empty, avoiding dead centered modals with no spotlight target.

| # | `GlobalKey` | Target Widget | `isCircle` | Padding / Radius | Title Key |
|---|---|---|---|---|---|
| 1 | `headerKey` | Workouts page header block (`LIBRARY` / `Workouts` / subtitle) | `false` | `6 / 16` | `workouts_tour_empty_header_title` |
| 2 | `emptyAddRoutineKey` | Primary `ElevatedButton.icon` (`workouts_build_new`) | `false` | `6 / 24` | `workouts_tour_empty_add_title` |

---

## 5. Functional Requirements & State Matrix

### Trigger & Non-Interference Guards
In `WorkoutsPage.build`, run inside `WidgetsBinding.instance.addPostFrameCallback`:
All conditions must hold to auto-start:
1. `context.mounted == true`
2. `ModalRoute.of(context)?.isCurrent == true`
3. `Get.isRegistered<WorkoutsTourController>()`
4. `!workoutsTour.hasCompletedTour` (`boxAuth.get('workoutsTourCompleted') != true`)
5. `!workoutsTour.isActive.value`
6. **Home tour guard:** `!(Get.isRegistered<AppTourController>() && AppTourController.to.isActive.value)`
7. **Pending edit sheet guard:** `!controller.hasPendingEditRoutine` (if `WorkoutsController` is opening a routine editor sheet immediately upon tab mount, do **not** launch the tour underneath/over the modal sheet).

### State Matrix

| State / Scenario | Expected Behavior |
|---|---|
| First visit, populated library, Home tour inactive | Starts 4-step tour immediately after frame layout; spotlights first `WorkoutCard` controls + dashed CTA. |
| First visit, empty library, Home tour inactive | Starts 2-step tour; spotlights header + primary "Build new routine" button. No crash, no unmounted card steps. |
| Subsequent visit (`workoutsTourCompleted == true`) | Does not start; zero overlay insertion. |
| User taps **Skip** on any non-final step | Dismisses overlay, sets `isActive = false`, writes `workoutsTourCompleted = true` to `boxAuth`. |
| User taps **Got it / Entendi** on final step | Dismisses overlay, sets `isActive = false`, writes `workoutsTourCompleted = true` to `boxAuth`. |
| Home tour (`AppTourController.isActive.value`) is currently active | Workouts tour does **not** start and does **not** mark `workoutsTourCompleted = true` (so it can still run on the next unblocked visit). |
| `WorkoutsController` has a pending edit sheet | Pending edit sheet opens normally; Workouts tour does **not** start and does **not** mark completed. |
| Guest user (`FirebaseAuth.instance.currentUser == null`) | Works 100% locally via Hive `boxAuth` with zero Firestore/network calls. |
| Authenticated user, offline / flaky network | Works 100% locally via Hive `boxAuth`. |
| Library mutates mid-tour (e.g., cloud sync deletes all routines) | `AppTourOverlay` sees `targetRect == null` and safely renders the centered tooltip over the scrim with zero exceptions. |
| Device has `MediaQuery.disableAnimations == true` | Existing `AppTourOverlay` honors `Duration.zero` automatically. |
| Light & Dark theme + `TextScaler` 1.3× on 360×800 | Reuses `AppTourOverlay` styling, ensuring no overflow or clipped controls in either `pt_BR` or `en_US`. |
| Controller disposed (`onClose`) while active | Removes `OverlayEntry`, clears `_entry`, sets `isActive = false`. |

---

## 6. Localization Copy (`app_translations.dart`)

Add all 12 keys to **both** `_en` and `_pt` maps in `lib/features/utils/l10n/app_translations.dart`. Reuse existing button keys (`tour_btn_skip`, `tour_btn_back`, `tour_btn_next`, `tour_btn_done`).

| Key | `en_US` | `pt_BR` |
|---|---|---|
| `workouts_tour_empty_header_title` | Your workout library | Sua biblioteca de treinos |
| `workouts_tour_empty_header_body` | All your training splits live here, ready to start or adjust anytime. | Todas as suas fichas ficam aqui, prontas para iniciar ou ajustar quando quiser. |
| `workouts_tour_empty_add_title` | Create your first routine | Crie sua primeira rotina |
| `workouts_tour_empty_add_body` | Tap here to pick exercises by muscle group, set loads, and pair bisets. | Toque aqui para escolher exercícios por grupo muscular, definir cargas e combinar bisets. |
| `workouts_tour_edit_title` | Tap to edit | Toque para editar |
| `workouts_tour_edit_body` | Open any routine card to change exercises, sets, reps, weights, or bisets. | Abra qualquer ficha para ajustar exercícios, séries, repetições, cargas ou bisets. |
| `workouts_tour_start_title` | Start your session | Inicie sua sessão |
| `workouts_tour_start_body` | Tap here to launch the workout timer and check off your sets as you train. | Toque aqui para iniciar o cronômetro e marcar suas séries durante o treino. |
| `workouts_tour_delete_title` | Delete safely | Exclua com segurança |
| `workouts_tour_delete_body` | Made a mistake? You get 5 seconds to undo right after deleting a routine. | Apagou sem querer? Você tem 5 segundos para desfazer logo após excluir uma ficha. |
| `workouts_tour_add_title` | Build a new routine | Criar nova rotina |
| `workouts_tour_add_body` | Add as many routines as your weekly split needs right from the end of the list. | Adicione quantas fichas sua divisão semanal precisar direto no fim da lista. |

---

## 7. Edge Cases Checklist

- [x] **Guest / Unauthenticated:** 100% local in Hive `boxAuth`; no Firestore or Gemini dependency.
- [x] **Offline:** Zero network requirement.
- [x] **Quotas / Cost:** 0 tokens, no AI/API calls.
- [x] **Regulatory / Safety:** Pure UI navigation hints; no medical, nutritional, or exercise prescription claims.
- [x] **Localization:** 100% `en_US` & `pt_BR` parity; sentence-case titles; no hardcoded user-facing strings.
- [x] **Key collisions:** Separate `GlobalKey`s for empty CTA (`emptyAddRoutineKey`) vs. populated dashed CTA (`addRoutineKey`); card keys attached strictly to `index == 0`.
- [x] **Scroll safety:** `AppTourController`'s `Scrollable.ensureVisible` pattern is mirrored in `WorkoutsTourController` so the bottom dashed button is scrolled into view cleanly on small screens (360×800).
- [x] **Persistence isolation:** `workoutsTourCompleted` never alters `appTourCompleted` or `appTourPending`.
- [x] **Repeated `build()` calls:** `isActive.value` guard prevents inserting duplicate `OverlayEntry` instances if `WorkoutsPage` rebuilds while the tour is open.
- [x] **Pending edit sheet conflict:** `WorkoutsController.hasPendingEditRoutine` prevents the tour from obscuring an incoming edit sheet.

---

## 8. Acceptance Criteria (QA Pass/Fail)

- **AC-1 (Overlay Reuse):** No duplicate tour overlay widget is created. `AppTourOverlay` (`app_tour_overlay.dart`) renders both Home and Workouts tours via a shared controller contract (`TourOverlayController`), and `AppTourStep` is reused directly.
- **AC-2 (Independent Persistence):** `WorkoutsTourController` persists completion in `boxAuth` under `'workoutsTourCompleted'` without modifying `'appTourCompleted'` or `'appTourPending'`.
- **AC-3 (First-Visit Auto-Trigger):** On the first visit to `WorkoutsPage` when `workoutsTourCompleted != true` and no blocker is active, the tour overlay appears automatically once after frame layout.
- **AC-4 (No Repeat After Completion or Skip):** Dismissing the tour via **Skip** or final **Got it / Entendi** sets `isActive = false` and `workoutsTourCompleted = true`. Subsequent visits to `WorkoutsPage` do not trigger the tour.
- **AC-5 (Home Tour Non-Interference):** When `AppTourController.to.isActive.value == true`, visiting `WorkoutsPage` does **not** start the Workouts tour and does **not** mark `workoutsTourCompleted = true`.
- **AC-6 (Pending Edit Sheet Non-Interference):** When `WorkoutsController.to` has a pending edit routine to open on mount, the Workouts tour does **not** start over the sheet and does **not** mark `workoutsTourCompleted = true`.
- **AC-7 (Empty Library Safety):** When `routines.isEmpty`, the tour runs strictly with the 2 empty-state steps (header + primary "Build new routine" button), produces zero Flutter/GetX exceptions, and never references unmounted `WorkoutCard` keys.
- **AC-8 (Populated Library Highlights):** When `routines.isNotEmpty`, the tour runs all 4 populated-state steps targeting the first routine card (`index == 0`) edit area, start session footer, delete icon, and bottom dashed "Build new routine" CTA, with no duplicate `GlobalKey` errors even when multiple routines exist.
- **AC-9 (Mid-Tour Missing Target Safety):** If a step's `GlobalKey.currentContext` becomes `null` while active, `AppTourOverlay` gracefully renders the centered tooltip card without throwing.
- **AC-10 (Navigation Controls):** `previous()` clamps at `0`, `next()` advances through steps and completes on the final step, and `skip()` dismisses and persists completion on any non-final step. Step counter renders accurately (`1 / 2`..`2 / 2` in empty state; `1 / 4`..`4 / 4` in populated state).
- **AC-11 (Localization & Theme/Scale Parity):** All 12 new translation keys exist with non-empty values in both `en_US` and `pt_BR` (`release_readiness_l10n_test.dart` passes). Light and dark themes render cleanly at `1.3x` `TextScaler` on a `360x800` viewport with zero overflow exceptions.
- **AC-12 (Automated Test Suite & Analysis):** New unit tests (`workouts_tour_controller_test.dart`) and widget tests (`workouts_tour_overlay_test.dart`) cover first-visit trigger, completion/skip persistence, Home-tour blocking, and empty + populated states. Existing Home tour tests, l10n parity test, and `flutter analyze` pass green.

---

## 9. Squad Action Plan

1. **`compasso-designer`:**
   - Review step count, tooltip placement, and cutout radii/padding on `WorkoutsPage` for both empty (2 steps) and populated (4 steps) states in Dark & Light modes at `360x800` (`1.3x` text scale).
   - Verify the Portuguese and English microcopy tone and length (no overflow on 2-button footer rows).
2. **`compasso-dev`:**
   - Extract `TourOverlayController` interface in `lib/features/tour/presentation/controllers/` and update `AppTourController` + `AppTourOverlay` (`app_tour_overlay.dart`) to use it.
   - Implement `WorkoutsTourController` (`lib/features/tour/presentation/controllers/workouts_tour_controller.dart`) and register it permanently in `lib/features/utils/getx/files/getx_controllers.dart`.
   - Expose `bool get hasPendingEditRoutine => _pendingEditRoutine != null;` on `WorkoutsController`.
   - Wire `GlobalKey`s and the post-frame `startIfEligible` trigger in `WorkoutsPage` and optional key parameters on `WorkoutCard` (passed **only** when `index == 0`).
   - Add the 12 `en_US` and `pt_BR` keys in `lib/features/utils/l10n/app_translations.dart`.
3. **`compasso-qa`:**
   - Add unit tests in `test/features/tour/workouts_tour_controller_test.dart` (empty vs. populated steps, independent Hive persistence, clamping, skip/complete, Home tour active guard).
   - Add widget tests in `test/features/tour/workouts_tour_overlay_test.dart` (first-visit trigger on `WorkoutsPage`, completion persistence, empty-state safety, populated-state `index == 0` uniqueness, Dark/Light + `pt_BR`/`en_US` + `1.3x` `TextScaler` on `360x800`).
   - Run `flutter test test/features/tour/ test/features/utils/l10n/release_readiness_l10n_test.dart` and `flutter analyze`.

---

## UX & UI Design Specification

- **Designer:** `compasso-designer`
- **Design System Sources:** [app_colors.dart](file:///Users/ramosi/Documents/Development/albert/albert/lib/features/utils/colors/app_colors.dart), [app_fonts.dart](file:///Users/ramosi/Documents/Development/albert/albert/lib/features/utils/fonts/app_fonts.dart), [app_tour_overlay.dart](file:///Users/ramosi/Documents/Development/albert/albert/lib/features/tour/presentation/widgets/app_tour_overlay.dart), [workouts_page.dart](file:///Users/ramosi/Documents/Development/albert/albert/lib/features/workouts/presentation/pages/workouts_page.dart), [workout_card.dart](file:///Users/ramosi/Documents/Development/albert/albert/lib/features/workouts/presentation/widgets/workout_card.dart)

---

### 1. Direction Anchors (Anti-Slop Baseline)

- **Product:** First-visit spotlight tour inside `WorkoutsPage` explaining how to edit, start, safely delete, and create workout routines.
- **Character:** `didactic, calm, gym-floor direct` *(no hype, no celebratory clutter)*.
- **World:** Albert's warm charcoal gym floor (`#0F0E0E -> #181717 -> #2B2A29`) and warm chalk paper light mode (`#FAF8F6 -> #F2EEE9 -> #FFFFFF`).
- **The Moment:** The single `2px` `AppColors.primary100` spotlight cutout isolating one real, interactive control at a time over a `72%` dimmed scrim.
- **Signature:** Zero duplicate chrome—reuses the existing `AppTourOverlay` card and tabular step badge (`1 / 4`, `1 / 2`) so the entire app teaches with one recognizable voice.

### 2. Subtract First & 20 Laws of UX Decisions

- **No duplicate overlay or new UI chrome (Occam's Razor & Law of Similarity):** Strictly reuses `AppTourOverlay` and `AppTourStep` via `TourOverlayController`.
- **No decorative icons, emojis, or extra progress bars (Subtract First / Dual Mechanism):** The tabular `stepNumber / totalSteps` pill already communicates progress (**Goal-Gradient**); adding dot indicators or sparkles would duplicate it.
- **Single primary action per step (Von Restorff):** Only `Next` / `Got it` carries the solid `AppColors.primary100` fill. `Skip` and `Back` stay quiet muted `TextButton`s.
- **Contextual, inline teaching (Paradox of the Active User):** Empty state runs **2 steps only** (never forces users through non-existent card steps); populated state runs **4 steps only** on `index == 0`.
- **Non-interference (Tesler's Law / Zeigarnik):** Never blocks an active Home tour or interrupts a pending routine edit sheet; defers silently without marking `workoutsTourCompleted = true`.
- **Safe deletion emphasized (Peak-End & Error Prevention):** Step 3 explicitly highlights the isolated `48x48` Delete button and reassures users of the `5s` Undo snackbar—reducing hesitation without adding a naggy confirmation modal.
- **Destructive separation (Fitts / Safety):** The tour itself has no destructive actions; `Back` sits opposite `Next`/`Got it` (`Spacer` / `Align.centerLeft`), and `Skip` sits top-right above the content spine.
- **No celebration noise on dismissal (Peak-End):** Completing a navigation tour simply dismisses cleanly back to the ready-to-use `WorkoutsPage`. Confetti/haptics are reserved strictly for real workout milestones (PRs, level-ups).

---

### 3. Screen Flows & Widget / Key Attachment Map

```mermaid
flowchart TD
    A["WorkoutsPage post-frame callback"] --> B{"Mounted + isCurrent + not completed + !isActive?"}
    B -- "No" --> Z["Render WorkoutsPage normally (0 overlay)"]
    B -- "Yes" --> C{"Home tour active OR pending edit sheet?"}
    C -- "Yes" --> Z
    C -- "No" --> D{"routines.isEmpty?"}
    D -- "Yes (2 steps)" --> E1["Step 1: headerKey (LIBRARY / Workouts / subtitle)"]
    E1 --> E2["Step 2: emptyAddRoutineKey (Build new routine pill)"]
    E2 --> DONE["Dismiss & persist workoutsTourCompleted = true"]
    D -- "No (4 steps)" --> P1["Step 1: firstRoutineEditKey (index == 0 body)"]
    P1 --> P2["Step 2: firstRoutineStartKey (index == 0 footer)"]
    P2 --> P3["Step 3: firstRoutineDeleteKey (index == 0 48x48 Delete)"]
    P3 --> P4["Step 4: addRoutineKey (dashed footer CTA)"]
    P4 --> DONE
    E1 -. "Skip" .-> DONE
    P1 -. "Skip" .-> DONE
    P2 -. "Skip" .-> DONE
    P3 -. "Skip" .-> DONE
```

**Widget Hierarchy & Key Ownership (`index == 0` uniqueness):**
```text
WorkoutsPage
├── SingleChildScrollView
│   └── Column
│       ├── KeyedSubtree(key: workoutsTour.headerKey)          ← empty step 1
│       │   ├── Text('workouts_library'.tr).overline()
│       │   ├── Text('workouts_title'.tr).display()
│       │   └── Text('workouts_subtitle'.tr).body1()
│       └── Obx(...)
│           ├── [Empty branch]
│           │   └── ElevatedButton.icon(key: workoutsTour.emptyAddRoutineKey) ← empty step 2
│           └── [Populated branch]
│               ├── ListView.builder
│               │   └── WorkoutCard(
│               │         routine: routines[index],
│               │         editKey: index == 0 ? workoutsTour.firstRoutineEditKey : null,
│               │         startKey: index == 0 ? workoutsTour.firstRoutineStartKey : null,
│               │         deleteKey: index == 0 ? workoutsTour.firstRoutineDeleteKey : null,
│               │       )
│               └── CustomPaint(key: workoutsTour.addRoutineKey, ...) ← populated step 4
```

*(Reuse existing `AppTourOverlay` inserted into `Overlay.maybeOf(context, rootOverlay: true)`.)*

---

### 4. Exact Geometry, Optical Padding & Concentric Cutout Radii

**Concentric Spotlight Rule:** Because `AppTourOverlay` inflates the target `Rect` outward by `step.padding`, each spotlight cutout matches the target widget concentrically with **`cutoutRadius = targetRadius + step.padding`** (no pinched corners):

| Branch & Step | `GlobalKey` | Target Radius | `step.padding` | Cutout `isCircle` | Recommended `step.borderRadius` | Target Size / Hit Floor |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Populated 1** | `firstRoutineEditKey` | `20` (top-left card) | `4.0` | `false` | **`24.0`** *(updated from `20` for concentric match)* | Card top area (`>= 48dp` tall) |
| **Populated 2** | `firstRoutineStartKey` | `20` (bottom card) | `4.0` | `false` | **`24.0`** *(updated from `20` for concentric match)* | Footer `minHeight: 48` |
| **Populated 3** | `firstRoutineDeleteKey` | circle (`r = 24`) | `4.0` | `true` | `28.0` (ignored when `isCircle: true`) | `48 x 48 dp` `IconButton` |
| **Populated 4** | `addRoutineKey` | `16` (dashed CTA) | `4.0` | `false` | **`20.0`** *(updated from `16` for concentric match)* | Full-width CTA (`>= 64dp` tall) |
| **Empty 1** | `headerKey` | `0` (text block) | `6.0` | `false` | `16.0` (soft framing around unboxed copy) | Full-width header block |
| **Empty 2** | `emptyAddRoutineKey` | `24` (pill CTA) | `6.0` | `false` | **`30.0`** *(updated from `24` for concentric match)* | `minHeight: 48`, `EdgeInsets.fromLTRB(17, 12, 20, 12)` (`-3px` leading-icon trim) |

**`_TourTooltipCard` Craft Audit (minimal targeted polish in `app_tour_overlay.dart`):**
- **Outer card:** `padding: const EdgeInsets.all(18)`, `borderRadius: BorderRadius.circular(20)`, `border: Border.all(color: AppColors.hairline(context))`.
- **Concentric inner CTA radius:** `max(20 - 1 - 18, 0.5 * 20) = 10` (existing `14` may be adjusted to `12` or `10` for tighter concentric harmony; optional polish).
- **2:1 Optical Padding:**
  - Step badge (`$stepNumber / $totalSteps`): `EdgeInsets.symmetric(horizontal: 10, vertical: 4)` (close to `2:1`).
  - Primary button (`Next` / `Got it`): prefer `EdgeInsets.symmetric(horizontal: 20, vertical: 10)` with `minimumSize: const Size(88, 48)` (replaces `horizontal: 16, vertical: 12` to hit the `2:1` optical ratio).
- **48dp Hit Target Fix (Android Floor):** Raise `Skip` `TextButton` `minimumSize` from `Size(48, 44)` (`app_tour_overlay.dart:201`) to **`Size(48, 48)`**.
- **360×800 + `1.3x` `TextScaler` Clamp Safety:** `app_tour_overlay.dart:54,62` currently clamps `topPos` / `bottomPos` using a hardcoded `220.0` estimated card height. Wrap tooltip positioning with `SingleChildScrollView` or reserve a dynamic `ConstrainedBox(maxHeight: screen.height - safeTop - safeBottom - 16)` + conservative `260.0` anchor clamp so tall `1.3x` Portuguese copy never clips off-screen.
- **Spacing Rhythm & Alignment Spines:** 2 spines inside tooltip card — left text spine (`badge`, `title`, `body`, `Back`), right action spine (`Skip`, `Next` / `Got it`). Gaps: `10px` (badge→title), `6px` (title→body), `16px` (body→action row).

---

### 5. Typography, Color & Dark/Light Contrast

**Type Scale (4 sizes total — well under 5-size cap; `Montserrat` via `AppFonts`):**
- Step badge: `.captionBold(tabular: true)` — `12px`, `w700`, `height: 1.35`, **`FontFeature.tabularFigures()`** so `1 / 4` → `4 / 4` never jitters horizontally.
- Title: `.subtitle1()` — `18px`, `w600`, `height: 1.28`.
- Body: `.body2()` — `14px`, `w400` (regular weight), `height: 1.50`.
- Action buttons (`Back`, `Next`, `Got it`): `.body2Bold()` — `14px`, `w700`, `height: 1.50` (`maxLines: 1, overflow: TextOverflow.ellipsis`).

**WCAG AA Contrast Matrix (actual rendered tooltip surface):**

| Token / Element | Dark (`surfaceCard` `#181717`) | Light (`lightCard` `#F2EEE9`) | Floor |
| :--- | :--- | :--- | :--- |
| Title (`AppColors.textPrimary`) | `#F5F3F0` (`~16.2:1`) | `#171514` (`~15.6:1`) | `>= 4.5:1` Pass |
| Body / Skip / Back (`AppColors.textMuted`) | `#9E9893` (`~6.3:1`) | `#5F5A56` (`~5.8:1`) | `>= 4.5:1` Pass |
| Badge (`AppColors.accentText` on `14%` orange tint) | `#FF7452` (`>= 5.2:1`) | `#C23616` (`>= 4.6:1`) | `>= 4.5:1` Pass |
| Hairline rim (`AppColors.hairline`) | `white @ 8%` | `black @ 8%` | Subtle edge Pass |
| Scrim (`Colors.black @ 72%`) | `0.72` | `0.72` | Focus isolation Pass |
| Primary CTA (`#FFFFFF` on `AppColors.primary100` `#FF5E3A`) | `~3.07:1` *(brand token — out of scope to alter globally; note future darker CTA fill `#D8431F` option for strict `4.5:1` small text)* | `~3.07:1` *(same)* | AA Large / Brand exception noted |

**Elevation Strategy:**
- **Dark mode:** Raised surface (`#181717` over dimmed `#0F0E0E`) + `1px` `white @ 8%` hairline border (avoid relying solely on heavy black drop shadow).
- **Light mode:** `1px` `black @ 8%` hairline + 2-layer shadow (`blurRadius: 4, offset: (0,2), black @ 6%` contact + `blurRadius: 24, offset: (0,10), black @ 14%` ambient).

---

### 6. Complete 6-State Matrix & Zero-Wait Behavior

| State | Expected UX & Visual Behavior |
| :--- | :--- |
| **1. Default / Populated (4 steps)** | Spotlights first `WorkoutCard` (`index == 0`) edit body → start footer → `48x48` Delete icon → bottom dashed CTA. Handles worst-case 2-line exercise previews and long `pt-BR` routine titles without shifting the cutout (`addPostFrameCallback` measures real `RenderBox`). |
| **2. Empty / First-Time (2 steps)** | Spotlights `headerKey` (`LIBRARY / Workouts / subtitle`) → `emptyAddRoutineKey` (`Build new routine` pill). Never mounts or references routine card keys; tells the user what lives here and leads straight to the single creation CTA. |
| **3. Loading / Zero-Wait** | `boxAuth.get('workoutsTourCompleted')` reads synchronously from local Hive (`< 1ms`, 0 tokens, no network). No spinner, no skeleton, no flash of tour when already completed. *(No `300ms`/`500ms` async wait applies because there is zero async fetch.)* |
| **4. Guest / Locked / Quota** | Identical experience for Guest (`currentUser == null`) and signed-in users. Zero Firestore calls, zero Gemini tokens, zero paywall/upsell friction. If Home tour is active or `hasPendingEditRoutine == true`, defers silently without persisting completion. |
| **5. Error / Offline Fallback** | 100% offline-safe. If a target widget unmounts mid-tour (e.g., sync deletes all routines) so `targetRect == null`, `AppTourOverlay` renders the centered tooltip card over the scrim with working `Back` / `Next` / `Skip` buttons—zero exceptions, zero trapped taps. |
| **6. Success / Peak-End** | Final `Got it` / `Entendi` or `Skip` immediately removes the overlay, sets `isActive = false`, and persists `workoutsTourCompleted = true` to `boxAuth`. No celebratory animation or toast noise—control returns immediately to `WorkoutsPage`. |

---

### 7. Motion & Reduced-Motion Specification

| Interaction | Duration | Curve | Reduced-Motion (`MediaQuery.disableAnimationsOf`) |
| :--- | :--- | :--- | :--- |
| **Scrim & spotlight step change** *(existing `AppTourOverlay`)* | `220 ms` | `Cubic(0.32, 0.72, 0.0, 1.0)` | `Duration.zero` (instant snap, opacity `1.0`) |
| **Auto-scroll target into view** (`Scrollable.ensureVisible`) | `220 ms` | `Cubic(0.32, 0.72, 0.0, 1.0)` | **`Duration.zero`** *(pass `disableAnimations ? Duration.zero : const Duration(milliseconds: 220)` in `WorkoutsTourController._ensureCurrentStepVisible`)* |
| **Tooltip button press** (`< 200px` wide) | `120 ms` | Material `InkWell` / `scale(0.97)` on `Cubic(0.32, 0.72, 0.0, 1.0)` | Instant state swap |
| **Overlay dismiss** (`Skip` / `Got it`) | `0 ms` *(existing instant removal)* | — *(if animated later, `150 ms` fade-out — `~30%` shorter than enter)* | `0 ms` |
| **Theme swap (Dark ↔ Light)** | `0 ms` | Instant (no mismatched color fade) | `0 ms` |

---

### 8. Bilingual Microcopy QA & Final Key Table

All 12 new keys verified: sentence case, verb-first on action steps, zero AI-hype words (*seamless, supercharge, magic, unlock*), zero emojis, zero trailing periods on titles, warm 1-on-1 personal trainer tone.

> **One grammatical refinement from PM draft:** `workouts_tour_add_title` (`pt_BR`) changed from infinitive `"Criar nova rotina"` → imperative **`"Crie uma nova rotina"`** so all 5 action-step titles share a consistent imperative voice (`Crie`, `Toque`, `Inicie`, `Exclua`, `Crie`).

| Key | `en_US` | `pt_BR` | Voice Check |
| :--- | :--- | :--- | :--- |
| `workouts_tour_empty_header_title` | Your workout library | Sua biblioteca de treinos | Header introduction |
| `workouts_tour_empty_header_body` | All your training splits live here, ready to start or adjust anytime. | Todas as suas fichas ficam aqui, prontas para iniciar ou ajustar quando quiser. | 1-on-1 warm |
| `workouts_tour_empty_add_title` | Create your first routine | Crie sua primeira rotina | Imperative verb-first |
| `workouts_tour_empty_add_body` | Tap here to pick exercises by muscle group, set loads, and pair bisets. | Toque aqui para escolher exercícios por grupo muscular, definir cargas e combinar bisets. | Concrete outcome |
| `workouts_tour_edit_title` | Tap to edit | Toque para editar | Imperative verb-first |
| `workouts_tour_edit_body` | Open any routine card to change exercises, sets, reps, weights, or bisets. | Abra qualquer ficha para ajustar exercícios, séries, repetições, cargas ou bisets. | Concrete outcome |
| `workouts_tour_start_title` | Start your session | Inicie sua sessão | Imperative verb-first |
| `workouts_tour_start_body` | Tap here to launch the workout timer and check off your sets as you train. | Toque aqui para iniciar o cronômetro e marcar suas séries durante o treino. | Concrete outcome |
| `workouts_tour_delete_title` | Delete safely | Exclua com segurança | Imperative verb-first |
| `workouts_tour_delete_body` | Made a mistake? You get 5 seconds to undo right after deleting a routine. | Apagou sem querer? Você tem 5 segundos para desfazer logo após excluir uma ficha. | Reassuring, specific (`5s`) |
| `workouts_tour_add_title` | Build a new routine | Crie uma nova rotina | Imperative verb-first *(updated)* |
| `workouts_tour_add_body` | Add as many routines as your weekly split needs right from the end of the list. | Adicione quantas fichas sua divisão semanal precisar direto no fim da lista. | Practical, concise |

*(Reused existing keys: `tour_btn_skip` `"Skip"` / `"Pular"`, `tour_btn_back` `"Back"` / `"Voltar"`, `tour_btn_next` `"Next"` / `"Próximo"`, `tour_btn_done` `"Got it"` / `"Entendi"`.)*

### 9. Handoff Notes for `compasso-dev`
1. Reuse `AppTourOverlay` + `AppTourStep` via `TourOverlayController` (no duplicate overlay file).
2. Update the 4 cutout radii to concentric values (`targetRadius + step.padding`): `firstRoutineEditKey` → `24`, `firstRoutineStartKey` → `24`, `addRoutineKey` → `20`, `emptyAddRoutineKey` → `30`.
3. In `app_tour_overlay.dart`, bump `Skip` `minimumSize` from `Size(48, 44)` to `Size(48, 48)`, consider `horizontal: 20, vertical: 10` padding on the primary button, and guard tall `1.3x` `pt-BR` tooltips against the hardcoded `220.0` offset clamp.
4. In `WorkoutsTourController._ensureCurrentStepVisible`, honor `MediaQuery.maybeDisableAnimationsOf(targetCtx) == true` by passing `Duration.zero`.
5. Use the updated imperative Portuguese string for `workouts_tour_add_title`: `'Crie uma nova rotina'`.
6. Do **not** alter `AppColors.primary100` globally inside this feature; contrast note is logged for a future token pass.
