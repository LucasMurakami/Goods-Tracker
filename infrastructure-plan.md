# Dispensa Livre — Infrastructure Plan (v1.0)

> Companion to [plan.md](plan.md). This doc covers **how** we build it. The product doc covers **what** we build and **why**.
> Scope: **Android MVP**, Flutter, offline-first, no backend.

---

## 1. Toolchain

| Tool | Version / Choice | Notes |
|---|---|---|
| Flutter | **3.47.x stable** | Installed at `D:\Programming-Libs-And-Dependencies\flutter` |
| Dart | 3.13.x | Bundled with Flutter |
| JDK | **17** (Temurin) | `flutter config --jdk-dir …\JDKs\jdk-17.0.15.6-hotspot` |
| Android SDK | `D:\Programming-Libs-And-Dependencies\Android\Sdk` | compileSdk = Flutter default; **minSdk 24** (Android 7.0) |
| Seed builder | Python 3.11+ & **DuckDB** | Only needed to regenerate the product seed |
| VCS | Git, trunk-based, short feature branches `NNN-feature-name` | Branch name = spec folder name |

> [!NOTE]
> **Why minSdk 24:** ML Kit and current camera plugins need ≥ 21. Flutter's newer toolchain
> pushes toward 24. That still covers over 97% of active Android devices, including older budget phones.

---

## 2. Spec-Driven Development (SDD) Workflow

We follow the **GitHub Spec Kit** layout and flow:

```mermaid
flowchart LR
    C["constitution.md<br/>(non-negotiables)"] --> S["spec.md<br/>(what & why)"]
    S --> P["plan.md<br/>(how)"]
    P --> T["tasks.md<br/>(ordered, testable steps)"]
    T --> I["Implement<br/>(one task = one commit)"]
    I -->|"spec drift?"| S
```

| Artifact | Location | Owner rule |
|---|---|---|
| Constitution | `.specify/memory/constitution.md` | Changes need explicit approval; every plan must pass its gates. |
| Feature spec | `specs/NNN-name/spec.md` | User stories + acceptance criteria. No tech details. |
| Feature plan | `specs/NNN-name/plan.md` | Architecture, packages, data model, risks. |
| Tasks | `specs/NNN-name/tasks.md` | Checklist. `[P]` = parallelizable. Tick it off as you go. |
| Research / data model | `specs/NNN-name/research.md`, `data-model.md` | Optional, when needed. |

**Rules**
1. No code without a task. No task without a spec requirement.
2. If implementation changes behavior, **update the spec first**.
3. Acceptance criteria in `spec.md` map 1:1 to tests where feasible.

Planned specs:

| # | Spec | Status |
|---|---|---|
| 001 | `pantry-mvp`: shell, design system, pantry, add flow (barcode + OCR), catalog, reminders, seed DB | **In progress** |
| 002 | `voice-and-read-aloud` (v1.1) | Backlog |
| 003 | `cosmos-lookup` (needs a tiny proxy backend) | Backlog |
| 004 | `nfce-receipt-import` | Backlog |

---

## 3. Repository Layout

```text
GoodsTracker/                     (repo root)
├── plan.md                       product plan
├── infrastructure-plan.md        this file
├── README.md
├── .specify/
│   └── memory/constitution.md
├── specs/
│   └── 001-pantry-mvp/
│       ├── spec.md
│       ├── plan.md
│       └── tasks.md
├── app/                          Flutter project (package: dispensa_livre)
│   ├── android/
│   ├── assets/
│   │   ├── db/seed_products.sqlite   generated, committed (≈ 4–6 MB)
│   │   └── sounds/success.wav
│   ├── lib/                      see §4
│   ├── test/
│   ├── l10n.yaml
│   ├── analysis_options.yaml
│   └── pubspec.yaml
├── tools/
│   └── seed_db/
│       ├── build_seed.py         DuckDB over OFF Parquet → SQLite
│       ├── category_map.csv      OFF category tags → app category keys
│       └── README.md
└── .github/workflows/ci.yml      analyze + test + build APK
```

The Flutter app lives in `app/` so specs, tools, and future backend (`server/`) stay out of the Dart package.

---

## 4. App Architecture

**Feature-first, layered inside each feature.** Kept intentionally simple: no DI framework beyond Riverpod, and no codegen for state (only for Drift).

```text
lib/
├── main.dart                     bootstrap (DB, notifications, timezone) → runApp
├── app/
│   ├── app.dart                  MaterialApp.router + theme + l10n
│   ├── router.dart               go_router, StatefulShellRoute (3 tabs)
│   └── theme/                    design tokens: colors, typography, spacing, components
├── core/
│   ├── db/                       Drift AppDatabase (user data) + SeedDatabase (read-only)
│   ├── l10n/                     ARB files + generated AppLocalizations
│   ├── feedback/                 haptics + success sound
│   ├── time/                     Clock abstraction (testable "today")
│   └── widgets/                  BigButton, ProductCard, StatusBadge, StepScaffold, …
└── features/
    ├── pantry/                   Minha Dispensa list, product detail, use/finish/discard
    ├── add_product/              linear add flow (state machine across steps)
    ├── scanner/
    │   ├── barcode/              camera + ML Kit barcode, GS1 AI(17) parser
    │   └── expiry_ocr/           camera + ML Kit text, ExpiryDateParser (pure Dart)
    ├── catalog/                  product lookup chain + local catalog
    ├── categories/               category defaults & expiry windows
    ├── alerts/                   Avisos tab + notification scheduling
    └── settings/                 digest time, about/credits (OFF attribution)
```

Each feature: `data/` (repositories, DAOs, API clients) · `domain/` (pure Dart models & logic) · `presentation/` (screens, widgets, controllers).

### State management
- **Riverpod** (`flutter_riverpod`), handwritten providers (no `riverpod_generator`).
- `StreamProvider`s over Drift `watch()` queries → the UI reacts automatically to DB changes.
- Add flow = one `Notifier` holding a `AddProductDraft` + current step.

### Navigation (go_router)
| Route | Screen |
|---|---|
| `/pantry` (tab 1) | Minha Dispensa |
| `/pantry/item/:id` | Product detail |
| `/add` (tab 2) | Add flow entry → pushes full-screen steps |
| `/add/scan-barcode`, `/add/product`, `/add/scan-expiry`, `/add/details`, `/add/done` | Linear steps |
| `/alerts` (tab 3) | Avisos |
| `/settings` | Settings (from app-bar button) |

---

## 5. Packages (pinned at implementation time)

| Concern | Package | Why |
|---|---|---|
| State | `flutter_riverpod` | Simple, testable |
| Routing | `go_router` | Official, supports shell routes for tabs |
| Database | `drift`, `drift_flutter`, `sqlite3_flutter_libs` · dev: `drift_dev`, `build_runner` | Typed SQL, reactive streams, migrations |
| Camera | `camera` | One camera stack for both scanners |
| Barcode | `google_mlkit_barcode_scanning` | On-device, EAN/UPC/DataMatrix/QR |
| OCR | `google_mlkit_text_recognition` | On-device Latin text v2 |
| HTTP | `http` | Enough for the OFF REST API |
| Images | `cached_network_image`, `image_picker` | OFF thumbnails cache, user photos |
| Notifications | `flutter_local_notifications`, `timezone`, `flutter_timezone` | Local scheduled digest |
| Permissions | `permission_handler` | Camera + notifications (Android 13+) |
| Sound | `audioplayers` | Success beep |
| i18n | `flutter_localizations`, `intl` (gen-l10n) | ARB-based |
| Paths | `path_provider`, `path` | DB & photo storage |
| Lints | `flutter_lints` (+ stricter rules) | |
| Tests | `flutter_test`, `mocktail` | |

> [!TIP]
> One `camera` + ML Kit stack (instead of `mobile_scanner` for barcodes + `camera` for OCR)
> keeps the APK smaller and lets both scanners share one `ScannerView` with the same
> UX: pulsing frame, torch, banners, manual fallback.

---

## 6. Data Layer

### 6.1 User database (`dispensa.sqlite`, Drift)

```mermaid
erDiagram
    CATEGORY ||--o{ PRODUCT : classifies
    PRODUCT ||--o{ PANTRY_ITEM : "stocked as"
    PRODUCT ||--o{ PRICE_RECORD : "price history"
    PANTRY_ITEM ||--o{ CONSUMPTION_EVENT : logs

    CATEGORY {
        text key PK "dairy, meat, canned..."
        int attention_days
        int urgent_days
        int sort_order
    }
    PRODUCT {
        int id PK
        text barcode "nullable, unique"
        text name
        text brand
        text quantity_label "e.g. 500 g"
        text image_url "OFF"
        text photo_path "user photo"
        text category_key FK
        text source "seed | off | manual"
        datetime created_at
    }
    PANTRY_ITEM {
        int id PK
        int product_id FK
        int quantity
        int price_cents "nullable"
        date expiration_date "nullable"
        text location "pantry | fridge | freezer"
        text status "active | used | discarded"
        datetime added_at
        datetime closed_at
    }
    PRICE_RECORD {
        int id PK
        int product_id FK
        int price_cents
        datetime recorded_at
    }
    CONSUMPTION_EVENT {
        int id PK
        int pantry_item_id FK
        text type "used | finished | discarded"
        int amount
        datetime at
    }
```

- Money stored as **integer cents** (BRL). Dates stored as date-only for expiry (no TZ bugs).
- Category **names are not stored**. They are l10n keys (`category_dairy`) so they translate for free.
- Migrations: Drift `schemaVersion` + step-by-step `MigrationStrategy`; schema snapshots in `drift_schemas/`.

### 6.2 Seed database (`assets/db/seed_products.sqlite`, read-only)

```sql
CREATE TABLE products (
  barcode       TEXT PRIMARY KEY,   -- GTIN, normalized (no leading zeros padding issues)
  name          TEXT NOT NULL,
  brand         TEXT,
  quantity      TEXT,
  category_key  TEXT                -- mapped via tools/seed_db/category_map.csv
) WITHOUT ROWID;
```

- Copied from assets to app storage on first launch (or on seed version bump), opened read-only.
- The lookup result is **copied into the user `PRODUCT` table** when the user saves, so the user DB is self-contained.

### 6.3 Per-category expiry windows (defaults, user-editable later)

| Key | pt-BR label | Attention (days) | Urgent (days) |
|---|---|---|---|
| `dairy` | Laticínios e ovos | 3 | 1 |
| `meat` | Carnes e peixes | 2 | 1 |
| `bakery` | Pães e bolos | 2 | 1 |
| `produce` | Frutas e verduras | 3 | 1 |
| `frozen` | Congelados | 14 | 3 |
| `beverages` | Bebidas | 14 | 3 |
| `grains` | Grãos, massas e farinhas | 30 | 7 |
| `canned` | Enlatados e conservas | 30 | 7 |
| `condiments` | Temperos e molhos | 30 | 7 |
| `snacks` | Biscoitos e doces | 14 | 3 |
| `other` | Outros | 7 | 2 |

`ExpiryStatus = expired (<0) | urgent (≤ urgent) | attention (≤ attention) | ok`. Pure Dart, unit-tested.

### 6.4 Product lookup chain

```mermaid
flowchart LR
    B["barcode"] --> L{"User catalog?"}
    L -->|hit| R["Result"]
    L -->|miss| S{"Seed DB?"}
    S -->|hit| R
    S -->|miss| O{"OFF API<br/>(online, 5 s timeout)"}
    O -->|hit| R
    O -->|"miss / offline"| M["Manual: photo + name"]
```

OFF call: `GET https://world.openfoodfacts.org/api/v2/product/{barcode}?fields=product_name,product_name_pt,brands,quantity,categories_tags,image_front_small_url`
with header `User-Agent: DispensaLivre/0.1 (Android; contact@…)` as OFF requires.

---

## 7. Seed DB Pipeline (`tools/seed_db`)

1. Download the OFF Parquet dump (Hugging Face `openfoodfacts/product-database`) **or** query it remotely with DuckDB `httpfs`.
2. Filter: `list_contains(countries_tags, 'en:brazil')`, valid GTIN (8/12/13/14 digits), non-empty name (prefer `pt` name).
3. Map `categories_tags` → app `category_key` via `category_map.csv` (first match by priority; else `other`).
4. Write SQLite with the schema in §6.2, run `VACUUM`, record `seed_version` in a `meta` table.
5. Output → `app/assets/db/seed_products.sqlite`. Commit along with a `SEED_INFO.md` (date, row count, ODbL notice).

Expected: **~20–28k rows, ~4–6 MB** (APK-compressed ~2–3 MB). Rebuilt each release.

> [!IMPORTANT]
> **Licensing:** ODbL means we must (a) credit Open Food Facts in the app's About screen, and
> (b) offer the derived seed DB under ODbL (e.g., publish the file in the repo or on releases).

---

## 8. Scanner Architecture

```mermaid
flowchart TD
    CAM["CameraController<br/>(NV21 stream, back camera)"] --> TH["Throttle ~4 fps"]
    TH --> MODE{"Mode"}
    MODE -->|barcode| BC["ML Kit BarcodeScanner"]
    MODE -->|expiry| TR["ML Kit TextRecognizer"]
    BC --> GS1["GS1 parser:<br/>AI(01) GTIN, AI(17) expiry"]
    TR --> EDP["ExpiryDateParser<br/>(pure Dart)"]
    GS1 --> RES["ScanResult"]
    EDP --> RES
    RES -->|"stable for 2 frames"| OK["Freeze + haptic + sound → next step"]
```

- **Stability check:** accept a barcode/date only after the same value is read in 2 consecutive frames → avoids misreads.
- **Guidance banners:** derived from signals: no text found for 3 s → "Aproxime mais"; low luminance (Y-plane mean) → "Precisa de mais luz / Ligue a lanterna".
- **Timeout:** after 15 s without a result → large banner + highlighted **"Digitar manualmente"**.

### ExpiryDateParser (core IP, heavily unit-tested)
- Normalize OCR noise: `O→0`, `I/l→1`, `S→5` *only inside digit groups*; collapse spaces around separators.
- Detect keyword context per line/block: positive `VAL|VALIDADE|VENC|VENCIMENTO|CONSUMIR ATÉ|EXP|BB|BEST BEFORE`; negative `FAB|FABRICAÇÃO|FABR|LOTE|L:|LT`.
- Patterns: `dd/mm/yy(yy)`, `dd.mm.yy`, `dd-mm-yy`, `dd mm yy`, `mm/yy(yy)`, `dd MMM yy`, `MMM/yy` (pt + en month abbreviations).
- `mm/yy` → last day of month.
- Scoring: +keyword proximity, −negative keyword, +future date, −more than 10 years ahead, −impossible date.
- Output: `ExpiryParseResult { date?, confidence: high | low | none, candidates[] }` → maps to UX states ✅ / ⚠️ / ❌.

---

## 9. Notifications

- **Daily digest** at the user-chosen time (default 09:00, `America/Sao_Paulo` via `flutter_timezone`).
- Strategy: **precompute & schedule the next 14 days** of one-shot digests whenever data changes or the app opens.
  Each notification already contains the right text ("2 produtos vencem esta semana: Leite, Iogurte").
  Day 15: a fallback "Abra o Dispensa Livre para ver seus produtos".
- Days with nothing urgent → no notification (avoids fatigue).
- `AndroidScheduleMode.inexactAllowWhileIdle` → **no `SCHEDULE_EXACT_ALARM` permission** needed; a few minutes of drift is fine.
- Reschedule on boot (`RECEIVE_BOOT_COMPLETED` handled by the plugin).
- Android 13+: request `POST_NOTIFICATIONS` in onboarding, with a plain-language explanation first.

---

## 10. Design System (summary)

| Token | Value |
|---|---|
| Font | **Atkinson Hyperlegible** (designed for low vision), bundled as asset, offline |
| Base text | 20 sp body, 24 sp titles, 32 sp headline. Respects OS scaling (tested at 200%) |
| Touch targets | Min 56 dp primary, 48 dp secondary |
| Colors | Warm light theme. Status colors checked for ≥ 4.5:1 text contrast: OK `#1B7F3B`, Attention `#8A6100` on `#FFF4CC`, Urgent `#B54708` on `#FFE8D6`, Expired `#B42318` on `#FDE4E2` |
| Status | Always **icon + text + color** |
| Motion | Short (≤ 250 ms), respects "remove animations" accessibility setting |

---

## 11. Internationalization

- `l10n.yaml` → `gen-l10n`, template `app_pt.arb` (pt-BR is the source language).
- Lint rule & review checklist: **no user-facing string literals in widgets**.
- Plurals via ICU (`{count, plural, =1{Vence amanhã} other{Vence em {count} dias}}`).
- Dates and currency via `intl` (`DateFormat.yMd(locale)`, `NumberFormat.simpleCurrency(locale)`).
- Category labels and notification text also come from ARB → adding `app_en.arb` / `app_es.arb` later needs no code change.

---

## 12. Quality: Testing, Lints, CI

| Layer | What | Tool |
|---|---|---|
| Unit | ExpiryDateParser (≥ 60 real-label fixtures), GS1 parser, ExpiryStatus, digest builder | `flutter_test` |
| DB | DAOs on in-memory Drift (`NativeDatabase.memory()`) | `flutter_test` |
| Widget | Pantry list, status badge, add flow steps, at 1.0× and 2.0× text scale | `flutter_test` |
| Accessibility | `meetsGuideline(androidTapTargetGuideline / textContrastGuideline / labeledTapTargetGuideline)` | `flutter_test` |
| Manual | Real-device scan matrix (lighting, curved cans, dot-matrix prints) | Checklist in spec |

**CI (GitHub Actions)**: `flutter analyze` → `flutter test` → `flutter build apk --debug` on every PR.

---

## 13. Build, Release & Privacy

- Flavors: not needed for MVP (single `release`). Signing config via `key.properties` (gitignored).
- Distribution: **Play Store internal testing → closed testing** with senior testers.
- **Privacy:** no account, no analytics SDKs, no ads. Only network call = OFF lookup (barcode only). Camera frames never leave the device.
- Play Data Safety form: "No data collected" (barcode lookup is not tied to a user).
- Backups: rely on Android Auto Backup for the app's DB for MVP (zero-effort restore on a new phone).

---

## 14. Risks & Mitigations (technical)

| Risk | Mitigation |
|---|---|
| Camera stream → ML Kit format issues on some devices | Use `ImageFormatGroup.nv21`; fall back to `takePicture()` + `InputImage.fromFilePath` |
| OCR on dot-matrix / curved prints | Torch toggle, stability check, quick manual pickers, parser fixtures from real photos |
| Seed DB bloat | Text-only; monitor size in CI (fail if > 10 MB) |
| OFF API downtime/slow (we observed 503s / 2-min responses) | 5 s timeout, never block the flow, fall to manual |
| Notification killed by OEM battery savers (Xiaomi, Samsung) | Onboarding tip screen + in-app Avisos tab is source of truth |
