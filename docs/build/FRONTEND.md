# FRONTEND

The 233 HTML files are visual references (Tailwind CDN + sample data). Do not copy them. Use `screens/phase-NN.md` digests and open an HTML file only for exact visual detail.

## Stack and layout
React 18 + TypeScript + Vite + Tailwind (compiled; no CDN, no remote images, no inline scripts) + React Router + TanStack Query. API client + types generated from `openapi.yaml` (`packages/contracts`); no hand-written fetch URLs.
```
apps/web/src/{app,routes/<area>/<screen>,features/<module>,components/ui,lib/{api,money,time,rbac},styles}
```
Routes come from `SCREEN_MAP.csv` (column `route`). One route file per screen; lazy-loaded per area.

## Design system
Tokens (colors, type, spacing, radii) are taken once from `frontend/stitch-export/stitch_hospitalityos_design_system/hospitalityos_design_system.md` into `styles/tokens.css` + Tailwind theme in Phase 1. Fonts self-hosted. Build `components/ui` once (Button, Input, Select, DataTable, Dialog, Toast, Badge, Tabs, EmptyState, MoneyCell, DateCell, StatusPill, Stepper, Board/Column). Screens compose these; no per-screen CSS.

## Screen templates (column `template` in SCREEN_MAP.csv)
dashboard · list-detail (table + side panel) · detail · wizard · board (kanban/live) · calendar · report-table · settings-form · mobile (single column, 48 px touch targets, sticky action bar) · display-board (KDS, dark, large type, no hover) · auth-flow · state-page.
Every screen must implement the states LOADING, EMPTY, ERROR (retry), DENIED (403), DISABLED_BY_PLAN (entitlement) and NOT_FOUND. Provide shared components; screens must not invent their own.

## Rules
1. Money: render from `*_minor` via `lib/money` only; never parse a displayed string; inputs convert to minor units at the boundary (string -> integer, reject > 2 decimals).
2. Never compute totals, tax, availability, discounts or balances in the browser except for display of server-provided figures. Preview calculators call `quote*`/server endpoints.
3. RBAC in UI is convenience only: hide/disable by `session.permissions`, but assume the server decides. Unknown permission -> hide.
4. Mutations: generate one `Idempotency-Key` per user intent (kept on retry), send `If-Match` from the entity's `ETag`, disable submit while pending, handle 412 with a "changed by someone else" dialog, 409 `inventory_unavailable` with alternatives.
5. Tenant/property: property switcher sets `X-Property-Id`; the server validates. Nothing tenant-related is stored in localStorage; no tokens in JS-readable storage.
6. Security headers/CSP: `default-src 'self'; img-src 'self' data:; script-src 'self'; connect-src 'self'` plus the Razorpay Checkout origins only on payment routes (check Razorpay docs for current origins). No `dangerouslySetInnerHTML` with user data. Escape everything; sanitise any rich text.
7. Accessibility: WCAG 2.1 AA, keyboard paths for POS/front desk, visible focus, `aria-live` for KDS/new orders, color not sole signal. Locale `en-IN`; strings in one catalogue for later i18n.
8. Guest portal/QR: public routes under `/g/*`, mobile-first, no staff chrome, tenant resolved from public slug or QR token only.
9. Performance budgets: first load < 200 KB JS gz for auth + shell, route chunks < 150 KB; tables virtualised > 200 rows; POS action < 100 ms perceived (optimistic only for non-money UI state).
10. Tests: component tests for each shared UI; Playwright per phase "Done when" journeys (login+MFA, create reservation, check-in, order -> KOT -> bill -> pay, refund approval).
