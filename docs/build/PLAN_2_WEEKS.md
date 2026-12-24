# PLAN: all 12 phases code-complete in 14 days (parallel tracks)

Owner decision D-33 (OWNER): target = every phase built, tested and demonstrable on staging by day 14. Legal documents, company/legal setup and legal sign-off are the owner's own work outside this plan. Non-legal items the owner still arranges: Razorpay account (live keys), hosting accounts, tax-code values entered by the owner or an advisor (data, not code).

Honest feasibility: ~466 operations, ~245 screens, 170 tables. This is only possible with 3-4 Claude Code sessions running in parallel from day 3, same-day PR review, and enough usage budget. If a track slips, cut from the bottom of its list (marked CUT-LINE), never from tests, security or money rules. Realistic risk: tracks C and D (finance, HR, CRM, BI) are the first to slip.

## Critical path (serial)
Day 1-3 Phase 01 foundation (nothing else can merge before it). Day 3-5 Phase 03 billing core (money engine: tax, invoices, payments, refunds, cash). From day 3 the other tracks start against contracts and stub the billing service interface; they integrate when P03 lands.

## Parallel tracks (each session = own git worktree + branch, one phase at a time, never touching another phase's files)
| Track | Phases | Days | CUT-LINE (drop last first) |
|---|---|---|---|
| Core | 01, then 03, then 02 | 1-3, 3-6, 7-8 | subscription UI polish, support tickets, announcements |
| A Hotel | 04, then 07 | 4-9, 10-11 | group blocks, service requests, incident reports, asset PM plans |
| B Restaurant | 05, then 06, then 08 | 4-8, 9-10, 11-12 | takeaway, QR pay, smart replenishment, RFQ (already deferred) |
| C Back office | 09, then 11 | 6-10, 11-13 | fixed assets, budgets, performance reviews, training |
| D Guest/BI | 10, then 12 | 8-11, 12-13 | segments/campaigns UI, scheduled reports, channel-manager adapter |
| Hardening (everyone) | 12 hardening slice | 13-14 | none: not optional |

Merge rules for parallel work: owner merges PRs one at a time; each track rebases on `main` daily; OpenAPI edits touch only operations with the track's `x-phase`; new migrations use the phase's numbered file series (`NN_<phase>_<change>.sql`, no two tracks share a number); shared kernel changes go through Core only (others request via a PR to Core); cross-module calls use the exported interfaces and event contracts in BACKEND_LOGIC.md so tracks never wait on each other's code.

## Daily rhythm
Morning: owner approves the day's slices in STATUS.md, starts sessions. Midday and evening: review PRs (diff + real `make verify` output), merge, rebase. A PR failing a gate is fixed before anything else on that track.

## Days
| Day | Milestone |
|---|---|
| 0 | merge pack, branch protection, accounts, `APPROVED PHASES 01` in STATUS.md |
| 3 | P01 merged; isolation + authz matrix + auth/MFA green in CI; `APPROVED PHASES 03,04,05` |
| 6 | P03 merged: Razorpay test-mode end to end, refunds, cash shifts, day-end; webhook suite green; `APPROVED PHASES 02,06,07,09` |
| 9 | P04 and P05 core merged (booking -> check-in -> folio; order -> bill -> pay) |
| 11 | P06, P07, P08, P09 merged; integration of events (stock consumption, journals, loyalty hooks) |
| 13 | P02, P10, P11, P12 feature-complete; all Done-when boxes ticked or listed as CUT |
| 14 | hardening results: QUALITY_GATES met, restore drill, ZAP baseline, seeded demo tenant, owner UAT; tag `v1.0.0-rc1` |

## "Ready for hotels" means (code side)
Self-service tenant creation and onboarding checklist; default roles/tax/series/chart-of-accounts seed per tenant; data import (rooms, rates, menu, customers); all money flows reconciled in tests; backups and restore proven; monitoring and alerts live; demo tenant for sales; runbooks exercised. Gates: `docs/build/QUALITY_GATES.md`.

## If you only get 80% by day 14
Ship the CUT-LINE items later; never ship with failing gates, with a missing audit/idempotency/RLS test, or with live money before the Razorpay webhook suite and the pilot-day reconciliation (invoices = gateway = cash, zero unexplained difference) pass.
