# Plan 001 — Pantry MVP

**Spec:** [spec.md](spec.md) · **Infra:** [infrastructure-plan.md](../../infrastructure-plan.md)

## Technical Context
| Item | Value |
|---|---|
| Language / SDK | Dart 3.13, Flutter 3.47 stable |
| Platform | Android, minSdk 24 |
| Storage | Drift (SQLite): user DB plus a read-only seed DB asset |
| State / Routing | Riverpod / go_router (StatefulShellRoute, 3 branches) |
| Camera / ML | `camera` + `google_mlkit_barcode_scanning` + `google_mlkit_text_recognition` |
| Notifications | `flutter_local_notifications` + `timezone` + `flutter_timezone` |
| Testing | `flutter_test`, `mocktail`, in-memory Drift |

## Constitution Check
| Gate | Pass? | How |
|---|---|---|
| I. Accessibility | ✅ | Design tokens enforce 56 dp / 20 sp; `StatusBadge` = icon+text+color; a11y guideline widget tests |
| II. Camera + fallback | ✅ | `ScannerView` always renders a manual-fallback button; date pickers for manual entry |
| III. Linear & forgiving | ✅ | Add flow = step stack; undo bar on pantry actions; `SuccessFeedback` service |
| IV. Offline & private | ✅ | Seed DB bundled; only the barcode is sent to OFF; no analytics |
| V. i18n | ✅ | gen-l10n with `app_pt.arb` template; categories are l10n keys |
| VI. Spec-driven & tested | ✅ | Parser/status/digest written test-first |
| VII. Simplicity | ✅ | No codegen besides Drift; 13 runtime deps, each justified in infra §5 |

## Key Design Decisions
1. **Domain is pure Dart** (`features/*/domain`): `ExpiryStatus`, `ExpiryDateParser`, `Gs1Parser`, `DigestBuilder`. No Flutter imports → fast tests.
2. **`Clock` provider** injects "today" so status and digest logic are deterministic in tests.
3. **Add flow state**: `AddProductController` (Riverpod `Notifier<AddProductDraft>`). Each step screen reads/writes the draft. Steps are routes under `/add/*`, pushed on the root navigator (full screen, no bottom bar, so the user can focus on one task).
4. **Scanner**: one `ScannerView` widget with a `ScanMode` (barcode | expiry), sharing the camera lifecycle, torch, pulsing frame, guidance banner, and manual fallback.
5. **Lookup chain** = ordered list of `ProductSource`s (`UserCatalogSource`, `SeedSource`, `OpenFoodFactsSource`). The first hit wins. Easy to add `CosmosSource` later.
6. **Notifications**: `ReminderScheduler.rescheduleAll()` runs on app start, after every pantry mutation (debounced), and when the reminder time changes. It schedules the next 14 days.

## Data Model
See [infrastructure-plan.md §6](../../infrastructure-plan.md). Tables: `categories`, `products`, `pantry_items`, `price_records`, `consumption_events`.

## Risks
- ML Kit camera stream formats → NV21 + fallback to still capture.
- Real-label parser accuracy → collect fixtures; the confirm step is always shown.
