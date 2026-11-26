# Dispensa Livre — Product Plan (v0.2)

> Status: **Decisions made → MVP in progress.** See §11 for the decision log and
> [infrastructure-plan.md](infrastructure-plan.md) for the technical setup.

---

## 1. Vision

**Dispensa Livre** is a mobile app that organizes a real-world home pantry (*dispensa*):
what's in it, how much, what it cost, and **when it expires**.

It is built **for older adults first**. Every design decision favors
large targets, plain language, camera-first input, and zero setup.

**One-line pitch:** *"Point the camera, and the app remembers your pantry for you."*

### Goals
- Reduce food waste and money lost to expired products.
- Make adding a product take **under 15 seconds** with no typing.
- Be usable by someone who has never installed an app before.

### Non-Goals (for now)
- Recipes, meal planning, nutrition tracking.
- Social/household sharing as a required step.
- Mandatory accounts or cloud login.

---

## 2. Target User

| Persona | Description | Needs |
|---|---|---|
| **Dona Maria, 72** (primary) | Lives alone or with spouse. Uses WhatsApp, little else. Reading glasses, mild hand tremor. | Big text, few buttons, no typing, clear "is it still good?" answer. |
| **Carlos, 45** (secondary) | Adult child who helps parents with technology. | Easy to install and set up for parents; optional peace of mind. |

**Age-related constraints to design for:**
- Reduced visual acuity & contrast sensitivity.
- Reduced fine motor precision (tremors, arthritis).
- Lower tolerance for hidden gestures, nested menus, and jargon.
- Higher anxiety about "breaking something" → needs undo and reassurance.

---

## 3. Core Features

| # | Feature | Description | MVP? |
|---|---|---|---|
| F1 | **Pantry Organizer** | Inventory list with photo, name, quantity, price, expiration date, location (pantry/fridge/freezer). | ✅ |
| F2 | **Barcode Scanner** | Scan EAN/UPC → fetch product name + photo from online DB, with local cache. | ✅ |
| F3 | **Expiration Date Reader (OCR)** | Read printed "VAL / VENC / Validade" dates from packaging via camera. | ✅ |
| F4 | **Expiration Reminders** | Local notifications + in-app color status (green / yellow / red). | ✅ |
| F5 | **Product Catalog** | History of every product ever scanned → instant re-add, price history. | ✅ (basic) |
| F6 | **Voice input & read-aloud** | Voice search; "Read to me" button that speaks product + expiry. | ⏳ v1.1 |
| F7 | **Receipt import (NFC-e QR)** | Scan Brazilian *nota fiscal* QR code → import items + prices in bulk. | 🔮 Future |
| F8 | **Caregiver mode** | Optional: a family member gets a weekly summary. | ❌ Not planned |
| F9 | **Shopping list** | Auto-suggest items that ran out / were consumed. | 🔮 Future |

---

## 4. Competitor Benchmark

### 4.1 Mainstream pantry / expiry apps

| App | Key Capabilities | Weakness for elderly users | Lesson for Dispensa Livre |
|---|---|---|---|
| **NoWaste** | Barcode, expiry tracking, lists, recipes (premium). | Data-heavy, dense UI. | Benchmark for expiry logic; simplify presentation. |
| **KitchenPal** | Barcode, large product DB, expiry alerts, recipes, meal plan, shopping list. | Feature bloat → cluttered. | Big product DB matters; strip everything else. |
| **Smart Pantry** | Barcode lookup, AI expiry detection from photos. | Household setup adds friction. | Good OCR reference; skip mandatory sharing. |
| **My Pantry Tracker** | Large UPC DB, quantity/price, cloud sync. | Spreadsheet-like UI. | Track price, but show it visually. |
| **FoodShiner** | Free, private, on-device, barcode, reminders, clean UI. | Still manual-entry heavy; no OCR. | Closest "simple + private" competitor. Beat it with OCR. |
| **PantryMind** | Pantry/fridge/freezer, low-stock alerts, smart lists. | Broad scope. | Location tagging is useful. |
| **InvenDo** | Storage locations, "opened/consumed" tracking. | Detailed = complex. | "Opened on" date is a nice optional field. |
| **MealBoard** (iOS, one-time purchase) | Pantry + barcode + expiry + meal planner. | iOS only, planner-centric. | One-time price model appeals to seniors. |
| **Best Before – Food Tracker** | Barcode, autocomplete, lifecycle tracking. | — | Autocomplete reduces typing. |
| **Fango** | Receipt photo → AI adds items + estimates expiry; no account. | Expiry is *estimated*, not read. | Receipt import is a huge typing saver (→ F7). |
| **CooZo** | Receipt OCR, barcode, meal planning. | All-in-one = heavy. | — |
| **Freshly (Expiry Tracker)** | Offline OCR of expiry dates. | Narrow scope. | Proves on-device date OCR is viable. |
| **NeverToss** | Receipt-based automatic inventory. | — | Same insight as Fango. |

### 4.2 From the brainstorm dump (focused / niche apps)

| App | Focus | Takeaway |
|---|---|---|
| **DLCScan** | Photo → AI extracts name, barcode, date; user validates. Strict color urgency list. | Color-coded urgency removes need to read small dates. **Adopt.** |
| **Expiry Date Scanner: Verify AI** | Point-and-capture; returns Valid / Expired / **Unclear** + reason. | Never fail silently; explain *why* the scan failed. **Adopt.** |
| **BEEP – Expiry Date Barcode Scanner** | Flat nav: Scan + List only. No recipes. | Strict feature isolation. **Adopt.** |
| **Grocery Elf** (formerly Pantry Check) | Photo-based AI inventory, estimated shelf life, push alerts. | Camera > keyboard. |
| **Expiration Alarm (Food & Meds)** | No login, local-only, rapid sequential scanning. | No account + "scan many in a row" mode. **Adopt.** |

### 4.3 Brazilian market

| App | Notes |
|---|---|
| **Despensa (Scanner, Validade e Lista)** | Popular in BR; barcode add/remove, expiry alerts, shopping list. **Direct local competitor.** |
| **Controle de Validade** | Simple home use; barcode often behind PRO paywall. |
| **QR Pantry** | Prints QR labels for jars/freezer containers. Interesting for homemade food. |
| **Blitz da Validade / Gestão de Validades / Scanoid** | B2B (retail/supermarkets). Not competitors, but proof of BR expiry-tracking demand. |

> [!NOTE]
> Some apps in 4.2 came from the brainstorm dump and web summaries. Before finalizing,
> install the top 5 and verify features hands-on (see §11 Next Steps).

### 4.4 Gap / Opportunity

**No competitor found is designed *specifically* for older adults.** All of them are designed for
general users and add accessibility only through OS settings.

Dispensa Livre's differentiation:
1. **Senior-first UI** (not an afterthought).
2. **Barcode + OCR date in one linear flow** (most apps do only one).
3. **Brazil-first**: pt-BR, BR date formats, BR product DB, NFC-e receipts.
4. **No account, offline-first, private.**

---

## 5. UX / UI Guidelines

### 5.1 Navigation & Layout
- **Persistent bottom tab bar** with text labels + icons. No hamburger menus.
- **3 tabs** (decided): `Minha Dispensa` · `Adicionar` (big center button) · `Avisos`.
  (Settings reachable from a labeled top-right button.)
- **Linear task flows**: one decision per screen, big "Next" button, clear "Back".
- No swipe-only actions. Every gesture has a visible button equivalent.

### 5.2 Scanner Interface (Barcode & OCR)
- Unobstructed camera feed; controls only on top/bottom edges with translucent backgrounds.
- **Targeting frame** ≥ 2 × 2 cm physical size; border **pulses** while scanning.
- Live plain-language banners: *"Aproxime mais"*, *"Precisa de mais luz"*, *"Segure firme"*.
- **Flashlight toggle** always visible (big, labeled).
- On success: **freeze frame + vibration + sound**, then go straight to the confirmation form.
- No action verbs on non-clickable text.

### 5.3 Error Handling & Fallbacks
- Failures shown as a **large banner**, never a tooltip/toast that disappears.
- Three-state OCR result: ✅ *Found* · ⚠️ *Unclear — please confirm* · ❌ *Not found*.
- **"Digitar manualmente"** button always visible on every scanner screen.
- Manual date entry via **big day / month / year pickers** (not a keyboard).
- **Undo** for deletes (snackbar with 10 s timer) + confirmation dialog for bulk actions.

### 5.4 Accessibility
- Light mode default (especially on scanner screens). Optional high-contrast mode.
- Contrast ≥ **4.5:1** for body text, ≥ 3:1 for large text & icons (aim for 7:1 / AAA).
- Touch targets ≥ **48 × 48 dp** (aim for 56 dp for primary actions).
- Base font ≥ 18 sp; fully respects OS font scaling (test at 200%).
- Full **TalkBack / VoiceOver** labels.
- Never rely on color alone: status = **color + icon + text** (e.g., 🔴 ⛔ "Vencido").
- Voice-to-text for search and names.

### 5.5 Data Display
- **Photo-first** product cards (large thumbnail).
- Relative time first, date second: **"Vence em 5 dias"** · *12/10/2026*.
- Urgency colors:

| Status | Rule (**per category**, decided) | Color | Label |
|---|---|---|---|
| OK | > attention window | Green | "Tudo certo" |
| Attention | ≤ attention window | Yellow | "Vence em X dias" |
| Urgent | ≤ urgent window | Orange | "Vence amanhã / hoje" |
| Expired | < 0 | Red | "Vencido" |

Windows vary by category (e.g., dairy 3/1 days, canned goods 30/7 days).
Full table in [infrastructure-plan.md §6](infrastructure-plan.md).

- Default sort: **soonest to expire first**.

### 5.6 Language & Tone
- pt-BR first. Short sentences, no jargon ("produto", not "item de inventário"; "código de barras", not "EAN").
- Reassuring microcopy: *"Pronto! Guardamos o arroz na sua dispensa."*

---

## 6. Key User Flows

### 6.1 Add a product (happy path)

```mermaid
flowchart TD
    A["Tap ADICIONAR"] --> B["Scan barcode"]
    B -->|Found in local catalog| D["Product card shown"]
    B -->|Not local| C["Lookup online DB"]
    C -->|Found| D
    C -->|Not found| C2["Take a photo + say/type name"]
    C2 --> D
    B -->|Can't scan| M["Type barcode or skip"]
    M --> C2
    D --> E["Scan expiration date (OCR)"]
    E -->|Clear| F["Confirm date (big text)"]
    E -->|Unclear| F2["Confirm or fix with date pickers"]
    E -->|Fail| F2
    F --> G["Quantity (+ / - buttons) & price (optional)"]
    F2 --> G
    G --> H["Save: sound + vibration + success screen"]
    H --> I["Add another? (sequential mode)"]
    I -->|Yes| B
    I -->|No| J["Back to Minha Dispensa"]
```

### 6.2 Use / remove a product
`Minha Dispensa` → tap product → big buttons: **`Usei 1`** · **`Acabou`** · **`Joguei fora`**
(tracking "thrown away" enables a future *"you wasted R$ X this month"* insight).

### 6.3 Reminders
- **One daily digest** at a user-chosen time (default 9:00) instead of many notifications.
- Notification text: *"2 produtos vencem esta semana: Leite, Iogurte."*
- Tapping opens the filtered list directly.

---

## 7. Technical Considerations

### 7.1 Platform & Framework ✅

**Decided: Flutter, Android-first MVP**, built with a Spec-Driven Development (SDD) workflow.

| Option | Pros | Cons |
|---|---|---|
| **Flutter** ✅ | Excellent ML Kit plugins, consistent UI, strong accessibility support, single codebase. | Dart learning curve. |
| React Native (Expo) | JS/TS ecosystem, `expo-camera`, `react-native-vision-camera` + ML Kit frame processors. | Native module setup for on-device OCR. |
| Native (Kotlin / Swift) | Best camera/OCR performance & accessibility. | Two codebases. |

### 7.2 Barcode Scanning
- **Google ML Kit Barcode Scanning** (on-device, offline, EAN-13/8, UPC, QR, DataMatrix).
- iOS alternative: Apple **VisionKit DataScanner**.

### 7.3 Product Databases

| Source | Coverage | Cost | Notes |
|---|---|---|---|
| **Open Food Facts** | Global, partial BR coverage | Free, open (ODbL) | Can contribute back new products. |
| **Bluesoft Cosmos** | Strong BR coverage (GTIN) | Paid daily quota plans (no public free tier) | Needs `X-Cosmos-Token`; proxy via backend to hide key. |
| **Local catalog (on-device)** | Everything the user scanned | Free | First lookup; works offline. |
| **Embedded seed DB** ✅ | All named BR products from OFF (~20–30k) | ~2–3 MB in APK | Offline coverage from day one. See sizing below. |

Lookup order: **local catalog → embedded seed → Open Food Facts → Cosmos (via proxy) → manual**.

#### Seed DB sizing (evaluation)

| Input | Value |
|---|---|
| OFF products tagged `countries: Brazil` (queried Oct 2026) | **36,680** |
| Estimated with a usable name (~55–75%) | ~20–28k |
| Bytes per row (GTIN, name, brand, qty, category key + index) | ~180–220 B |
| **Text-only SQLite** | **~4–6 MB raw → ~2–3 MB compressed in APK** |
| With thumbnails (~8 KB each) | ~200 MB ❌ not viable |

**Decision:** bundle **all named BR products, text-only** (no images). Images load on demand
from the OFF CDN and get cached. Rebuild the seed every release with a DuckDB script
over the OFF Parquet dump. Optional later: download a bigger catalog on Wi-Fi after install.

> [!IMPORTANT]
> OFF data is **ODbL** (share-alike for the database) and images are **CC-BY-SA**.
> The app must credit Open Food Facts, and the derived seed DB must be published under ODbL.

### 7.4 Expiration Date OCR
- **Google ML Kit Text Recognition v2** (on-device, Latin script, offline).
- Post-processing parser (the hard part):
  - Keywords: `VAL`, `VALIDADE`, `VENC`, `VENCIMENTO`, `CONSUMIR ATÉ`, `BEST BEFORE`, `EXP`.
  - **Ignore** `FAB`, `FABRICAÇÃO`, `LOTE`, `L:` → avoid picking manufacturing date.
  - Formats: `DD/MM/YY`, `DD/MM/YYYY`, `DD.MM.YY`, `MM/YY`, `MM/YYYY`, `DD MMM YY`, `JAN/27`.
  - Heuristic: if two dates found, the **later** one is likely the expiry.
  - Reject impossible dates; flag low confidence → "Unclear" state.
- Optional future: cloud vision LLM fallback for hard labels (needs connectivity & privacy review).

> [!TIP]
> **GS1 2D barcodes** (DataMatrix / GS1 Digital Link QR) can encode the expiry date
> (Application Identifier **17**). Brazil's retail is migrating toward 2D codes.
> Parse AI 17 when present → expiry with **zero OCR**.

### 7.5 Storage & Notifications
- **Offline-first**, local SQLite (e.g., Drift / SQLite / WatermelonDB).
- No account required. Optional backup (export file / Google Drive) is post-MVP.
- Local scheduled notifications (Android exact alarms permission considerations; iOS 64-pending limit → use daily digest).

### 7.6 Draft Data Model

```text
Product (catalog)          PantryItem (instance in pantry)     PriceRecord
- id                       - id                                - id
- barcode (GTIN)           - product_id → Product              - product_id
- name                     - quantity                          - price
- brand                    - unit (un, kg, L)                  - date
- photo_uri                - price_paid                        - store (optional)
- category                 - purchase_date
- source (local/OFF/cosmos)- expiration_date                   ConsumptionEvent
- created_at               - opened_date (optional)            - id
                           - location (pantry/fridge/freezer)  - pantry_item_id
                           - status (active/used/discarded)    - type (used/discarded)
                                                               - date
```

---

## 8. MVP Scope (v1.0)

**In:**
- Bottom nav (3 tabs), Minha Dispensa list with color status.
- Barcode scan → local + Open Food Facts lookup → manual fallback.
- OCR expiration date with confirmation + big date pickers fallback.
- Quantity +/-, optional price.
- Daily digest notification.
- Use / Finished / Thrown away actions with undo.
- Embedded BR seed catalog (text-only).
- Per-category expiry windows.
- pt-BR only, **but every string goes through l10n (ARB)** so more languages are a drop-in.
- Android only. Free, no ads.

**Out (later):** Cosmos integration, voice, NFC-e receipt import,
shopping list, backup/sync, iOS.

---

## 9. Roadmap (rough)

| Phase | Focus |
|---|---|
| **0. Research** | Hands-on competitor teardown, 5 interviews with seniors, paper prototypes. |
| **1. Design** | Design system (type scale, colors, components), Figma prototype, usability test with seniors. |
| **2. MVP build** | F1–F5 basic, Android. |
| **3. Field test** | 10–20 senior users for 2–4 weeks; measure add-time, scan success rate, retention. |
| **4. v1.1** | Voice, read-aloud, Cosmos, iOS. |
| **5. v2** | NFC-e receipt import, shopping list, waste insights. |

### Success Metrics
- Time to add a product (target: median < 15 s with barcode + OCR).
- Barcode recognition rate for BR products (target: > 80%).
- OCR date correct on first try (target: > 70%; remainder via quick confirm).
- 30-day retention among senior testers.

---

## 10. Risks

| Risk | Mitigation |
|---|---|
| Low BR coverage in Open Food Facts | Local catalog, seed DB, Cosmos later, contribute back to OFF. |
| OCR misreads (curved packaging, dot-matrix prints, glare) | Flashlight, confirm step, "Unclear" state, fast manual pickers. |
| Picking FAB date instead of VAL | Keyword-aware parser + "later date wins" heuristic + user confirm. |
| Notification fatigue / ignored alerts | Single daily digest, user-chosen time. |
| Seniors abandon after setup | No account, guided first-run with 1 practice scan. |
| Cosmos API cost | Only call when all free sources fail; cache forever. |

---

## 11. Decision Log ✅

| # | Topic | Decision | Date |
|---|---|---|---|
| 1 | Monetization | **Free** for now (focus on traction). No ads. | 2026-10-06 |
| 2 | Framework | **Flutter**, built with Spec-Driven Development (GitHub Spec Kit layout). | 2026-10-06 |
| 3 | Platforms | **Android-only MVP**. iOS later. | 2026-10-06 |
| 4 | Caregiver mode | **Not now.** | 2026-10-06 |
| 5 | Embedded product DB | **All named BR products from OFF, text-only** (~20–28k rows, ~2–3 MB). See §7.3. | 2026-10-06 |
| 6 | Tab structure | **3 tabs**: Minha Dispensa · Adicionar · Avisos. | 2026-10-06 |
| 7 | Expiry thresholds | **Per category** (editable defaults). | 2026-10-06 |
| 8 | Language | **pt-BR only**, i18n-ready from day one (ARB / `gen-l10n`, no hardcoded strings). | 2026-10-06 |

## 12. Next Steps
- [x] Decide framework & answer open questions.
- [x] Write [infrastructure-plan.md](infrastructure-plan.md) + constitution + MVP spec.
- [ ] Build MVP (see `specs/001-pantry-mvp/tasks.md`).
- [ ] Install & tear down: **Despensa (BR)**, **FoodShiner**, **NoWaste**, **KitchenPal**, **BEEP**.
- [ ] Collect 30 real BR product photos to test date-OCR formats (VAL/FAB layouts).
- [ ] Test Open Food Facts hit rate with 50 common BR barcodes.
- [ ] Low-fi wireframes of: Pantry list, Add flow, Scanner, Product detail.
