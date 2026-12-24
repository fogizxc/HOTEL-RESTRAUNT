# Screens: Phase 03 Billing & Payments

Source HTML: `frontend/stitch-export/stitch_hospitalityos_design_system/<folder>/code.html` (open only if the digest is not enough). Status: CHANGE = build from design with changes listed; BUILD = as designed; DEFER; MISSING = no design exists, create it.

Generic change for every CHANGE screen ("[generic]"): Remove hard-coded sample data and ₹ strings; render money from integer minor units; replace Tailwind CDN + remote images with the built design system (FRONTEND.md); add loading/empty/error/denied states.

## /billing/cash-management-pos-register-recon  `cash_management_pos_register_recon`
- list-detail | perm `cash.shifts.view` | api Cash | CHANGE
- Digest: Sections: Cash Management & POS Register Reconciliation; POS Cash Register Shifts Received (Panel 04) | Columns: Outlet & Terminal, Cashier & Shift, Opening Float, Net Cash Sales, Expected, Counted, Diff, Recon Status | Actions: Record Bank Deposit

## /billing/cash-register-shifts  `cash_register_shifts`
- list-detail | perm `cash.shifts.view` | api Cash | CHANGE
- Digest: Sections: Shift #SHF-2026-1123-B · Dinner Service; Drawer Cash Movements; Recent Closed Shifts | Columns: Shift ID, Terminal, Cashier, Total Sales, Cash Variance, Status | Actions: Record Cash Drop / Payout, Close Active Shift

## /billing/day-end  MISSING M05: Cash drawer, open bills, settlements checklist; only mentioned inside night audit.
- list-detail | perm `dayend.close.execute` | api - | MISSING

## /billing/gateway  MISSING M03: Account reference, mode, webhook status; no secrets shown.
- list-detail | perm `billing.gateway.manage` | api - | MISSING

## /billing/invoices  MISSING M04: Only a hotel invoices page exists.
- list-detail | perm `billing.invoices.view` | api - | MISSING

## /billing/invoices-billing  `invoices_billing_royal_grand_hotel_pms`
- list-detail | perm `billing.invoices.view` | api Invoices | CHANGE
- Digest: Columns: Invoice #, Guest, Room & Stay, Tax, Total, Status, Actions | Actions: + Issue invoice, Preview, Send

## /billing/payment-exceptions  MISSING M02: Unmatched/duplicate/out-of-order gateway events need an operator view.
- list-detail | perm `billing.settlements.view` | api - | MISSING

## /billing/payments-deposits  `payments_deposits_royal_grand_hotel_pms`
- list-detail | perm `billing.payments.view` | api Payments | CHANGE
- Digest: Sections: Transaction Directory | Columns: Txn ID, Guest & Folio, Method & Provider, Date (IST), Amount, Status | Actions: + Record payment
- Change: Gateway status comes from server events; show intent states; refunds need approval. [generic]

## /billing/refund-approvals  MISSING M01: Maker-checker for refunds; only embedded as a button today.
- list-detail | perm `billing.refunds.approve` | api - | MISSING
