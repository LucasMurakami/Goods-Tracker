# Dispensa Livre — Constitution

> Non-negotiable principles. Every `specs/*/plan.md` must pass the **Constitution Check** below
> before implementation. Changes to this file require explicit project-owner approval.

**Version:** 1.0.0 · **Ratified:** 2026-10-06

---

## I. Senior-First Accessibility (NON-NEGOTIABLE)
- Touch targets ≥ **48 dp** (primary actions ≥ 56 dp).
- Text contrast ≥ **4.5:1**; base body text ≥ 20 sp; layouts must work at **200% OS text scale**.
- Status is never conveyed by color alone: always **icon + text + color**.
- Every interactive element has a semantic label for TalkBack.
- No swipe-only, long-press-only, or hidden-gesture actions.
- No hamburger menus. Navigation = 3 persistent, labeled bottom tabs.

## II. Camera-First, Keyboard-Last
- Every data-entry step offers a camera path **and** a visible manual fallback.
- Manual dates use large pickers, never free-text keyboard input.
- The scanner must never fail silently. It always tells the user what went wrong and what to do.

## III. Linear, Forgiving Flows
- One decision per screen. Always a clear "Voltar" and a big primary "Continuar".
- Destructive actions are undoable (≥ 10 s) or confirmed with plain-language dialogs.
- Success is confirmed with **visual + haptic + sound** feedback.

## IV. Offline-First & Private
- The app is fully usable with no internet (except looking up unknown barcodes online).
- No accounts, no analytics SDKs, no ads, no tracking.
- Camera frames and user data never leave the device. Only the barcode is sent to Open Food Facts.

## V. Plain Language & i18n-Ready
- pt-BR, short sentences, no jargon (no "EAN", "SKU", "OCR" in the UI).
- **Zero hardcoded user-facing strings**. Everything goes through ARB / `AppLocalizations`.
- Dates, plurals, and currency are formatted with `intl` according to locale.

## VI. Spec-Driven & Tested
- No code without a task. No task without a spec requirement.
- Domain logic (date parsing, expiry status, lookup chain, digest text) is pure Dart and **unit-tested first**.
- `flutter analyze` must be clean and `flutter test` green before merge.

## VII. Simplicity
- Prefer fewer screens, fewer settings, fewer dependencies.
- No feature from the "Non-Goals" list (recipes, meal planning, social, accounts) without amending this constitution.

---

## Constitution Check (copy into each plan.md)

| Gate | Pass? |
|---|---|
| I. Targets/contrast/scale/semantics addressed | ☐ |
| II. Camera path + manual fallback for each input | ☐ |
| III. Linear flow, undo, multi-sensory feedback | ☐ |
| IV. Works offline; no new data leaves the device | ☐ |
| V. All strings in ARB; locale-aware formatting | ☐ |
| VI. Tasks traceable to spec; domain logic unit-tested | ☐ |
| VII. No non-goal features; dependencies justified | ☐ |
