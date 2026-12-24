# BACKEND LOGIC (what every service must do; read the section for your slice)

Notation: TX = one database transaction with tenant context. "emit" = insert into `outbox_events` in the same TX. "audit" = insert `audit_events` in the same TX. Errors use CONVENTIONS.md codes. All handlers: permission+scope -> validate -> idempotency -> TX.

## 1. State machines (illegal transitions return 409 `state_conflict`; every transition is audited)
| Entity | Allowed transitions | Guards / side effects |
|---|---|---|
| reservation | inquiry->quoted->pending_payment->confirmed; confirmed->checked_in->checked_out; confirmed|pending_payment->cancelled; confirmed->no_show; pending_payment|quoted->expired | pending_payment holds inventory until `quote_expires_at`; confirm needs deposit captured if `deposit_required_minor>0`; check_in needs room assigned+clean/inspected (setting), ID verified when property requires; every transition writes `reservation_status_history` |
| stay | in_house -> checked_out | checkout needs folio balance 0 or approved settlement; frees `room_allocations` after departure; room -> dirty, HK task created |
| folio | open -> closed | closed only with invoice issued; closed rejects entries (DB) |
| table_session | active -> closed | no unsettled bills; one active per table (DB) |
| order | draft->placed->accepted->in_preparation->ready->served->completed; placed|accepted->rejected; any pre-served->cancelled | QR/online orders need `accept`; cancel after KOT fired needs permission + reason and cancels ticket items |
| order_item | active -> void | void after KOT fired needs approval; reverses stock consumption if already consumed |
| kitchen_ticket | new->acknowledged->preparing->ready->served; any->cancelled | monotonic except recall/refire (new ticket_item with `refire_of_id`) |
| bill | open -> settled | open -> void | settle only when allocated payments >= total; settled immutable; issues invoice |
| payment_intent | created->requires_action|pending->captured|failed|cancelled|expired | captured only by verified webhook/gateway fetch |
| payment | captured -> partially_refunded -> refunded; captured -> disputed | refunded_minor <= amount (DB) |
| refund | requested -> approved -> processing -> completed; requested -> rejected; processing -> failed | approver != requester; completed only on provider webhook |
| invoice | draft -> finalized | number at finalize; immutable after |
| cash_shift | open -> closed | blind count; variance reason; manager approval if variance != 0 |
| housekeeping_task | pending->assigned->in_progress->done->inspected; done->rejected->in_progress | inspected sets room condition `inspected`; fail returns to cleaning |
| purchase_order | draft->approved->sent->partially_received->received->closed; draft|approved|sent->cancelled | approver != creator; GRN cannot exceed ordered qty (+tolerance) |
| journal | draft -> posted | balanced, period open, creator != poster (manual) |
| payroll_run | draft->calculated->approved->paid | preparer != approver; immutable from approved |
| subscription | trialing->active->past_due->grace->cancelled (active<->past_due on payment) | restrict features in grace end, never delete data |

## 2. Core transactional algorithms
**createReservation** (TX): validate dates/occupancy/restrictions -> price each night from `room_rates` (reject closed/min-stay) -> for each night `UPDATE room_type_inventory SET sold=sold+n` (CHECK = overbooking guard; 0 rows or violation -> 409 `inventory_unavailable` listing alternatives) -> insert reservation (policy snapshot, quote expiry) + reservation_rooms (rate snapshot) -> status `pending_payment` if deposit>0 else `confirmed` -> history, audit, emit `reservation.created`.
**modify/cancel** (TX, If-Match): release old nights (`sold-n`), take new, re-price from snapshot rules; cancel computes fee from `policy_snapshot` and arrival time in property tz; deletes `room_allocations`; emits `reservation.cancelled`; refund via billing (request, approval above threshold).
**expireHolds** (job): for `pending_payment` past expiry -> `expired`, release inventory once (guard on status in WHERE).
**assignRoom** (TX): room type matches or upgrade permission; insert `room_allocations` for `[arrival,departure)` (EXCLUDE -> 409); replace previous allocation; audit.
**checkIn** (TX): reservation confirmed & arrival <= today(+early policy) -> room allocation exists -> create stay (unique in-house per room) -> create master folio -> transfer deposit payment as negative `deposit` entry -> room occupancy `occupied` -> reservation `checked_in` -> emit `stay.checked_in`.
**postFolioCharge / postBillToRoom** (TX): load folio open + stay in_house -> price from catalogue/bill (never client) -> insert folio_entries (+ tax lines) with idempotency key and `source_domain/source_id` (unique) -> audit -> emit `folio.charge_posted`.
**checkOut** (TX): balance = sum(entries); if !=0 require settlement option -> finalize invoice (series, gapless number) -> close folio -> stay checked_out -> room dirty + HK task -> free allocation tail -> emit `stay.checked_out`, `invoice.finalized`.
**nightAudit(property, business_date)** (TX per property, re-runnable): lock `night_audits(property,date)` row (unique) -> for each in-house stay post room charge + tax (unique source `(night_audit, stay+date)`) -> mark no-shows (confirmed, arrival < date, not checked in) -> post no-show fee per snapshot -> expire overdue holds -> advance business date -> summary -> emit `night_audit.completed`. Second run posts nothing new.
**placeOrder** (TX): resolve destination (session/stay/QR capability) -> for each line load menu item/variant/modifiers (must be active+available) -> compute price/tax snapshots -> insert order+items (idempotency unique) -> emit `order.placed` (KDS routing and stock reservation consume it).
**generateBill/settleBill** (TX): recompute totals from active order items (discount, service charge, tax per line, round-off) -> bill row (CHECK sum) -> settle: payments allocated >= total -> finalize invoice -> bill settled -> table session close option -> emit `bill.settled`, `invoice.finalized`.
**splitBill** (TX): lock order items FOR UPDATE -> create child bills + `bill_items` (trigger rejects over-allocation) -> recompute child totals (tax per item; remainder paise to part 1) -> void parent.
**finalizeInvoice** (TX): lock draft -> verify lines sum = totals -> `app.next_invoice_number` -> set finalized, number, issued_at -> emit `invoice.finalized` (finance posts journal, loyalty earns).
**collectOnlinePayment**: createIntent (TX, outstanding computed, one live intent per source) -> gateway order call (outside TX, idempotent by intent id as receipt) -> store provider_order_id -> browser checkout -> webhook (BILLING.md s5) -> TX: intent captured + payment + allocation + emit `payment.captured`; if source fully paid emit `source.paid`.
**requestRefund/approveRefund** (TX): lock payment FOR UPDATE; ceiling trigger; approver != requester + step-up -> gateway refund (`X-Refund-Idempotency` = refund id) -> processing -> webhook completes -> payment.refunded_minor updated, folio/bill credit entry, emit `refund.completed`.
**receiveGoods** (TX): PO status receivable -> per line qty <= remaining (+tolerance) -> batch rows -> ledger `receipt` entries (idempotency key per GRN line; trigger updates balances) -> weighted-average cost update -> PO status -> emit `goods.received`.
**consumeStock(order.settled)** (job, idempotent by `order_id`): explode recipe version effective on order date (+wastage bps) -> ledger `consumption` FEFO; insufficient stock = record shortage exception (do not block sales unless item flagged strict) -> emit `stock.low` if below reorder level.
**postJournal(source event)** (TX, idempotent by `(legal_entity, source_type, source_id)`): lookup `posting_rules` -> build balanced lines -> insert posted entry in open period (else queue to exceptions) -> never edit; reversal on `refund.completed`/credit note.
**runPayroll(month)** (TX): lock run -> for each active employee: structure + attendance days + leave + manual lines -> lines (CHECK net=gross-deductions) -> approve by another user -> emit `payroll.approved` -> journal.
**erasure(customer)** (TX): replace PII with tombstone, delete marketing profile/documents unless retention duty, keep invoices with minimal buyer fields, write DSR completion + audit without PII.

## 3. Event catalogue (outbox; consumers must be idempotent by `(consumer, event_id)`)
| Event | Producer | Consumers |
|---|---|---|
| reservation.created/modified/cancelled | hotel | billing (deposit/refund), notifications, crm, reports |
| stay.checked_in / stay.checked_out | hotel | housekeeping (task), billing, notifications, loyalty |
| folio.charge_posted | hotel/restaurant | finance |
| order.placed / order.item_voided / order.cancelled | restaurant | kitchen (tickets), inventory (reserve/reverse) |
| ticket.ready | kitchen | restaurant (notify waiter/guest) |
| bill.settled | restaurant | inventory (consume), loyalty, finance, notifications |
| invoice.finalized | billing | finance (journal), loyalty (earn), notifications (send), reports |
| payment.captured / payment.failed | billing | owning module (hotel/restaurant mark source paid), finance |
| refund.completed | billing | finance (reverse), loyalty (reverse), notifications |
| goods.received | inventory | finance (AP/stock journal) |
| stock.low | inventory | procurement suggestions, notifications |
| payroll.approved | hr | finance |
| night_audit.completed | hotel | finance, reports |
| consent.changed | crm | campaigns (suppression) |
| subscription.changed / tenant.suspended | platform | entitlement cache bust, notifications |

## 4. Scheduled jobs (pg-boss; all idempotent, tenant context per job)
expire reservation holds (1 min) · expire payment intents + refetch pending (5 min) · outbox relay (continuous) · reconcile stuck refunds (15 min) · FEFO expiry alerts (daily) · PM work-order generation (daily) · loyalty expiry (daily) · depreciation (monthly) · metric snapshots (hourly/daily) · scheduled reports (cron) · retention purge: OTP/idempotency/webhook receipts/ID documents (daily, dry-run logged) · night audit reminder · subscription renewal + grace handling (daily) · malware scan (event) · backup verification (daily).

## 5. Authorisation checklist per handler
1. operation in route table with `x-permission`; 2. membership active and MFA-verified (and step-up if flagged); 3. entitlement for the feature; 4. scope covers target property/outlet (resource looked up inside tenant TX, else 404); 5. record-level rules (own payslip, own team, own cart); 6. segregation of duties checks; 7. business-state check; 8. audit.

## 6. Posting rules (default mapping, editable per legal entity in `posting_rules`)
invoice.finalized: Dr Receivable|Cash-in-transit, Cr Revenue (room, F&B, other by line type), Cr Output CGST/SGST/IGST, Cr Service charge payable · payment.captured: Dr Gateway clearing, Cr Receivable · settlement matched: Dr Bank, Dr Gateway fees + tax on fees, Cr Gateway clearing · cash shift close: Dr Cash, Cr Cash clearing (variance to Cash short/over) · goods.received: Dr Inventory, Dr Input tax (if claimable), Cr GRNI · consumption: Dr COGS, Cr Inventory · payroll approved: Dr Salary expense, Cr Salary payable/statutory payable · refund.completed / credit note: reverse the original lines. Tips: Dr Gateway clearing/Cash, Cr Tips payable (not revenue). Account codes are tenant data; the rules table is seeded from a default chart at tenant creation.

## 7. Never do
Compute money in floats · update ledger rows · write another module's tables · call gateway inside an open DB transaction longer than needed (create intent -> commit -> call -> store) · trust webhook/body fields for tenant · log request bodies · swallow DB constraint errors (map them) · use `SELECT *` in repositories exposed to clients (explicit column lists, no PII leakage).
