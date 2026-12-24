# DECISIONS

Tags: OWNER = chosen by owner (Dec 2026). DEFAULT = my choice, safe to proceed. REVIEW = needs owner/legal/accountant sign-off before go-live (build proceeds with the default).
Supersedes `handoff/decisions/OPEN-DECISIONS-REGISTER.md` (ADR numbers kept for traceability).

## Owner choices
| ID | Decision | Tag |
|---|---|---|
| D-01 | Scope: all 12 workspaces, delivered in 12 phases (money phases first). | OWNER |
| D-02 | Payments: Razorpay (UPI/cards/netbanking via hosted Checkout) + cash. India GST. ADR-003, ADR-005. | OWNER |
| D-03 | Staff login: email+password then TOTP MFA. Guests: phone/email OTP (no guest passwords). | OWNER |
| D-04 | Tenancy: one SaaS; organisation = tenant; many legal entities, properties and outlets per tenant. | DEFAULT (from spec) |
| D-05 | One product, modules switched by plan entitlements (hotel, restaurant, kitchen, HR...), not two codebases. | DEFAULT |

## Architecture defaults
| ID | Decision | Tag |
|---|---|---|
| D-06 | Modular monolith, TypeScript (Node 22 LTS), PostgreSQL 16, Fastify API, React + Vite + Tailwind (built, no CDN) web app, pg-boss jobs (no Redis in v1), S3-compatible storage, SSE for KDS. | DEFAULT |
| D-07 | Money: BIGINT minor units + ISO currency. v1 trades in INR only; FX deferred (ADR-004). | DEFAULT |
| D-08 | Double-booking/overbooking/negative stock are stopped by DB constraints (see schema), not only by app code. Overbooking OFF (`overbook_limit=0`). ADR-013. | DEFAULT |
| D-09 | Migrations = the SQL files in `docs/build/schema/`, applied with `psql` as `hos_owner`; runtime = `hos_app`. | DEFAULT |
| D-10 | Online-only POS/KDS (ADR-011). Offline screens: connection-lost banner + in-memory draft only. | DEFAULT |
| D-11 | IDs are UUID. Timestamps `timestamptz` UTC. Business date per property timezone with cutoff (default 04:00). | DEFAULT |
| D-12 | Hosting vendor-neutral containers; preferred region India (Mumbai) for data residency comfort. ADR-001. | REVIEW |
| D-13 | Sessions: opaque server-side, `__Host-` cookie, idle 30 min, absolute 12 h, CSRF header. MFA required for every staff membership (`mfa_required=true`). Step-up window 10 min. | REVIEW |
| D-14 | Staff login lockout: 5 failures -> 15 min lock; guest OTP: 5 attempts, 10 min expiry, 3 sends/hour/destination. | DEFAULT |

## Domain defaults
| ID | Decision | Tag |
|---|---|---|
| D-15 | Reservation states: inquiry, quoted, pending_payment, confirmed (= "booked"), checked_in, checked_out, cancelled, no_show, expired. | DEFAULT |
| D-16 | Deposit, free-cancel window, late-cancel and no-show penalties live on the rate plan; a snapshot is copied to the reservation at booking. | DEFAULT |
| D-17 | Tax: effective-dated `tax_codes` (rates in basis points) configured per tenant by the accountant. NO statutory rate is hard-coded. Hotel room GST depends on tariff band; restaurant GST per item tax_code. CGST/SGST split intra-state, IGST inter-state by place of supply. | REVIEW (CA) |
| D-18 | E-invoicing (IRN/QR) and e-way bills out of v1; schema has `invoices.irn` for later. | REVIEW (CA) |
| D-19 | Invoice numbers: gapless per legal entity + fiscal year + series, max 16 chars (`INV/26-27/000123`), assigned only at finalisation in the same transaction. Corrections via credit/debit notes. | DEFAULT |
| D-20 | Service charge configurable per outlet, taxed with the principal supply; tips are not taxed, not revenue, stored on the payment. | REVIEW (CA) |
| D-21 | Round-off to nearest INR 1 only on final restaurant bills (configurable), stored as `round_off_minor`. Tax rounded half-up per line, in paise. | DEFAULT |
| D-22 | Inventory valuation: weighted average per item/location (ADR-007). FEFO for expiry-tracked items. | DEFAULT |
| D-23 | Room QR (ADR-008): QR alone grants no identity. Room-charge needs `verifyRoomGuest` (OTP to the guest phone on the reservation, or room PIN printed at check-in). | DEFAULT |
| D-24 | Table session auto-warn after 15 min idle, closed only by staff (ADR-010). QR quota = plan entitlement (ADR-009). | DEFAULT |
| D-25 | CRM merges are human-approved, verified-identity only (ADR-018). Marketing needs per-channel consent; every send re-checks consent. | DEFAULT |
| D-26 | Payroll v1: salary structure + attendance + manual statutory lines; no built-in PF/ESI/PT/TDS engine (ADR-015). Maker-checker approval. | REVIEW |
| D-27 | Biometric: attendance punches only, never templates (ADR-016). | DEFAULT |
| D-28 | Support access: no impersonation; time-boxed, audited, read-only grant approved by the tenant (ADR-021). | DEFAULT |
| D-29 | Custom domains, e-signature, RFQ comparison, forecasting model, delivery-partner integrations, recruitment: out of v1 (ADR-022/025). | DEFAULT |
| D-30 | SaaS plans/prices/trial/grace are data (versioned plans); no prices in code (ADR-023/024). Subscription payments use the same Razorpay intents (`source_type=subscription`). | DEFAULT |
| D-31 | Channel manager = later adapter behind `integrations` (phase 12); inbound bookings go through the same reservation service + idempotency. | DEFAULT |
| D-33 | Target: all 12 phases code-complete by day 14 using parallel tracks (PLAN_2_WEEKS.md). Legal work is done by the owner outside the plan. Cut-lines per track if time runs out. | OWNER |
| D-32 | Messaging provider (email/SMS/WhatsApp) undecided (ADR-017). Outbox + adapter interface only; India SMS needs DLT registration. | REVIEW |

## Data retention defaults (ADR-014, 019)
| Class | Default | Tag |
|---|---|---|
| Guest ID documents | delete 12 months after check-out unless a legal duty requires longer; number encrypted, last4 visible | REVIEW (counsel) |
| Tax invoices, ledgers, journals, payments | 8 years, never deleted before | REVIEW (CA) |
| Audit events | 7 years | REVIEW |
| Consent history | life of relationship + 3 years | REVIEW |
| OTP challenges / idempotency records | 1 day / 48 hours | DEFAULT |
| Webhook receipts | 13 months | DEFAULT |
| Backups | PITR 14 days, daily snapshots 35 days; RPO 15 min, RTO 4 h (ADR-020) | REVIEW |

## Spec conflicts found and resolved
| ID | Conflict | Decision |
|---|---|---|
| C-01 | ADR-011 online-only vs two offline-recovery screens | Online-only; screens DEFER/CHANGE (D-10). |
| C-02 | Money "integer minor units OR NUMERIC" left open in `04-DATABASE-MODEL` | BIGINT minor units (D-07). |
| C-03 | Overlap prevention "exclusion constraint OR allocator" | Both: exclusion on `room_allocations`, counters on `room_type_inventory` (D-08). |
| C-04 | Starter `contracts/openapi.yaml` used `/guest-session` and the doc `/guest-sessions`; starter was invalid and had 17 operations | Replaced by `docs/build/openapi/openapi.yaml`; public routes are `/public/...` and `/guest/...`. Starter deleted. |
| C-05 | Master prompt phases 0-6 vs this pack's 12 phases | 12 phases (money first) win; master prompt deleted. |
| C-06 | Portal screen "simulated checkout" vs real gateway | Real Razorpay Checkout; browser result is never trusted (BILLING.md). |
| C-07 | Requested lifecycle "booked/checked-in/checked-out/cancelled/no-show" vs spec's 9 states | Spec's superset kept; `confirmed` = booked (D-15). |
| C-08 | Panel 03 "payments & deposits" and panel 04 "cash register" both own cash | Billing phase 03 owns tenders, shifts, refunds; hotel/restaurant call it. |
