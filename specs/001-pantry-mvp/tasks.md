# Tasks 001 — Pantry MVP

Legend: `[P]` parallelizable · `→ ACx.y` spec traceability · Tick `[x]` when done.

## Phase 1 — Setup
- [x] T001 Add dependencies & dev deps to `app/pubspec.yaml`; set `minSdk 24`, app label "Dispensa Livre"
- [x] T002 [P] `analysis_options.yaml` with stricter lints
- [x] T003 [P] gen-l10n: `l10n.yaml`, `lib/core/l10n/app_pt.arb` → NFR4
- [x] T004 [P] Bundle Atkinson Hyperlegible font; design tokens + `ThemeData` in `lib/app/theme/`
- [x] T005 App shell: `go_router` with 3-tab `StatefulShellRoute`, big labeled `NavigationBar` → Constitution I

## Phase 2 — Foundation (blocks all stories)
- [x] T006 Drift `AppDatabase` schema (5 tables) + default categories inserted on create
- [x] T007 [P] `Clock` provider
- [x] T008 [P] **TEST FIRST** `ExpiryStatus` + `ExpiryWindows` (per category) → AC1.2, AC1.3
- [x] T009 DAOs/repositories: `PantryRepository`, `ProductRepository`, `CategoryRepository` + in-memory DB tests
- [x] T010 [P] Core widgets: `BigButton`, `StatusBadge`, `ProductThumb`, `StepScaffold`, `UndoBar` helper
- [x] T011 [P] `SuccessFeedback` (haptic + sound asset)

## Phase 3 — US1 Pantry list
- [x] T012 `pantryItemsProvider` (watch active items joined with products, sorted) → AC1.1
- [x] T013 `PantryScreen`: summary header, location chips, item cards, empty state → AC1.2–1.6
- [x] T014 Widget tests (incl. 2.0× text scale + a11y guidelines)

## Phase 4 — US5 Detail & actions
- [x] T015 `PantryItemScreen` with Usei 1 / Acabou / Joguei fora + undo → AC5.1–5.3
- [x] T016 Edit expiry/quantity/location → AC5.4

## Phase 5 — US2/US4 Add flow (manual path first)
- [x] T017 `AddProductController` + `AddProductDraft`
- [x] T018 Step screens: product confirm/manual name + category tiles → AC2.5, AC2.6
- [x] T019 Expiry manual pickers (`BigDatePicker`) + "Sem validade" → AC3.4
- [x] T020 Details step: qty −/+, price (BRL), location tiles → AC4.1–4.3
- [x] T021 Save + success screen + "Adicionar outro" + price record → AC4.4, AC4.5

## Phase 6 — Barcode scanning & lookup
- [x] T022 **TEST FIRST** `Gs1Parser` (AI 01 / 17, FNC1/GS separators, Digital Link URLs) → AC2.7
- [x] T023 `ScannerView` (camera, NV21 stream, throttle, pulsing frame, torch, banner, fallback) → AC2.2
- [x] T024 Barcode mode with 2-frame stability + feedback → AC2.3
- [x] T025 Lookup chain: `UserCatalogSource`, `SeedSource`, `OpenFoodFactsSource` (5 s timeout) + tests → AC2.4, AC7.1
- [x] T026 Last price hint on product confirm → AC7.2

## Phase 7 — Expiry OCR
- [x] T027 **TEST FIRST** `ExpiryDateParser` with fixtures (VAL/FAB, all formats, OCR noise) → AC3.2, AC3.5
- [x] T028 Expiry mode in `ScannerView` + found/unclear/not-found UX → AC3.1, AC3.3

## Phase 8 — Reminders & Avisos
- [x] T029 **TEST FIRST** `DigestBuilder` (which items, text, plural, max 3 names) → AC6.2
- [x] T030 `ReminderScheduler` (14-day precompute, inexact, timezone) → AC6.2, AC6.3
- [x] T031 `AlertsScreen` grouped list → AC6.1
- [x] T032 Onboarding permission explainer + Settings (reminder time, Sobre/credits) → AC6.4, AC6.5, AC8.1

## Phase 9 — Seed catalog
- [x] T033 `tools/seed_db/build_seed.py` (DuckDB → SQLite) + `category_map.csv`
- [x] T034 Generate `app/assets/db/seed_products.sqlite` + `SEED_INFO.md`

## Phase 10 — Polish
- [x] T035 [P] README (setup, run, SDD workflow)
- [x] T036 [P] GitHub Actions CI (analyze, test, build APK)
- [ ] T037 Real-device scan test matrix & fixes
