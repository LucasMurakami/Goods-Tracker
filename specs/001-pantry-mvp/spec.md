# Spec 001 — Pantry MVP

**Branch:** `001-pantry-mvp` · **Status:** In progress · **Created:** 2026-10-06
**Inputs:** [plan.md](../../plan.md), [constitution](../../.specify/memory/constitution.md)

---

## Summary
An older adult can register products from their real pantry by pointing the phone camera
at the barcode and the printed expiry date. They see their pantry sorted by urgency, mark
products as used or thrown away, and get one gentle daily reminder about products that are about to expire.

---

## User Stories & Acceptance Criteria

### US1 — See my pantry at a glance (P1)
*As Dona Maria, I want to open the app and immediately see which products need attention.*

- **AC1.1** The app opens on the **Minha Dispensa** tab, showing active items sorted by expiration date (soonest first; items without a date last).
- **AC1.2** Each item shows: photo (or category icon), name, quantity, and a **status badge** with icon + text + color: *Vencido* / *Vence hoje* / *Vence amanhã* / *Vence em N dias* / *Tudo certo*.
- **AC1.3** Status thresholds come from the item's **category** (see the infrastructure plan, §6.3).
- **AC1.4** A summary header shows counts: "N vencidos · N vencem logo".
- **AC1.5** Empty state: friendly illustration + a big "Adicionar primeiro produto" button.
- **AC1.6** A filter chip row lets the user switch between *Todos · Despensa · Geladeira · Freezer* (big chips, ≥ 48 dp).

### US2 — Add a product by scanning (P1)
*As Dona Maria, I want to add a product without typing.*

- **AC2.1** The **Adicionar** tab starts a linear flow: Barcode → Product confirm → Expiry date → Quantity/Price/Location → Done.
- **AC2.2** Barcode step: live camera, pulsing target frame, torch button, and an always-visible **"Não tem código / Digitar"** button.
- **AC2.3** On a stable read (same code in 2 frames), the camera freezes, the phone vibrates, a sound plays, and the flow advances.
- **AC2.4** Lookup order: user catalog → bundled seed → Open Food Facts (online, ≤ 5 s) → manual entry.
- **AC2.5** Product confirm step shows name, brand, and image (if any) with big **"Sim, é esse"** and **"Corrigir"** buttons. Category is pre-selected when known and can be changed with large tiles.
- **AC2.6** If the product is not found: the user takes a photo (optional) and enters the name (keyboard; voice in v1.1) and picks a category.
- **AC2.7** If a GS1 2D code includes an expiry date (AI 17), the expiry step is pre-filled and shown as a confirmation.

### US3 — Read the expiry date with the camera (P1)
- **AC3.1** Expiry step: live camera with a frame and the hint "Aponte para a data de validade (VAL)".
- **AC3.2** The parser prefers dates near `VAL/VALIDADE/VENC/EXP` and ignores `FAB/LOTE` dates. When there are several candidates, it picks the latest plausible one.
- **AC3.3** Result states: **found** → big date with "Está certo?" (Sim / Corrigir) · **unclear** → banner "Não tenho certeza" plus the candidate preselected in the pickers · **not found after 15 s** → large banner + "Escolher a data" button.
- **AC3.4** Manual entry uses big day / month / year pickers (no keyboard). A "Sem validade" option is available.
- **AC3.5** `MM/YY` dates resolve to the last day of that month.

### US4 — Quantity, price, location (P1)
- **AC4.1** Quantity uses big − / + buttons (default 1, min 1).
- **AC4.2** Price is optional, entered in BRL with a numeric keypad, formatted as R$.
- **AC4.3** Location is chosen from 3 big tiles: Despensa (default) · Geladeira · Freezer.
- **AC4.4** Saving shows a success screen ("Pronto! {produto} foi guardado.") with **"Adicionar outro"** (returns to the barcode step) and **"Ver minha dispensa"**.
- **AC4.5** When a price is entered, a price record is added to the product's price history.

### US5 — Use up or discard a product (P1)
- **AC5.1** Tapping an item opens its detail page: big photo, name, status, expiry date, quantity, price, and location.
- **AC5.2** Big actions: **"Usei 1"** (−1 quantity; at 0 the item becomes *used*), **"Acabou"** (marks used), **"Joguei fora"** (marks discarded).
- **AC5.3** Every action shows an **undo** bar for 10 s.
- **AC5.4** The user can edit the expiry date, quantity, and location from the detail page.

### US6 — Daily reminder & Avisos tab (P1)
- **AC6.1** The **Avisos** tab lists expired items, then urgent items, then attention items, each group with a clear heading.
- **AC6.2** One daily notification at the chosen time (default 09:00) lists up to 3 product names plus the total count. No notification on days with nothing to report.
- **AC6.3** Tapping the notification opens the Avisos tab.
- **AC6.4** On first launch, the app explains why notifications are useful before asking for permission.
- **AC6.5** Settings let the user change the reminder time with a big time picker.

### US7 — Catalog memory (P2)
- **AC7.1** Every product saved is stored in the user catalog. Scanning it again skips the online lookup.
- **AC7.2** The product confirm step shows "Última vez: R$ X,XX em DD/MM" when a price history exists.

### US8 — About & credits (P2)
- **AC8.1** Settings → "Sobre" shows the app version and the credit "Dados de produtos: Open Food Facts (ODbL)".

---

## Non-Functional Requirements
- **NFR1** Works fully offline, except the online barcode lookup.
- **NFR2** Cold start to a usable pantry list in < 2 s on a mid-range device.
- **NFR3** All screens pass Flutter's tap-target, contrast, and labeled-tap-target guidelines.
- **NFR4** All strings live in `app_pt.arb`. Adding a new locale needs no code changes.
- **NFR5** APK (release, arm64) < 40 MB.

## Out of Scope
Voice input, read-aloud, Cosmos, NFC-e import, shopping list, backup/sync, iOS, caregiver mode.

## Open Clarifications
- None blocking. Category list may be refined after real-product testing.
