# BILLING (tax, invoices, folios, payments, refunds, gateway)

Tables: `schema/03_billing_payments.sql` (+ folios in 04, bills in 05). API: tags Tax, Invoices, Payments, Cash, Day End, Settlements, Webhooks. Decisions: D-02, D-17..D-21 (tax rates are REVIEW with the accountant; never hard-code).

## 1. Pricing and tax (server only)
1. Price source: room = `room_rates` for each night of the stay snapshotted into `reservation_rooms.rate_snapshot`; F&B = `menu_items.base_price_minor` + variant + modifiers at order time, snapshotted into `order_items`. Client sends ids/quantities only.
2. Line taxable = `qty * unit_price - line_discount - allocated_bill_discount` (discount allocated pro rata, remainder paise to the largest line).
3. Tax per line = half-up(taxable * `rate_bps` / 10000) using the `tax_codes` row effective on the **supply date** (business date). Hotel room rate band is chosen from the nightly tariff per the tenant's configured tax code mapping.
4. Split: same state as property -> CGST = floor(tax/2), SGST = tax - CGST; different place of supply -> IGST. Service charge (if enabled for the outlet) is a separate taxable line. Tips excluded.
5. Round-off only if the outlet enables it (nearest INR 1, bills only). Invariant (DB CHECK): `total = subtotal - discount + service_charge + tax + round_off`.
6. Buyer GSTIN optional; if present validate format and `place_of_supply`. B2C invoices carry no GSTIN.

## 2. Invoice lifecycle
`draft` (editable, no number) -> `finalized` (number assigned, locked; DB trigger blocks UPDATE/DELETE of invoice and lines). Corrections = credit note (`kind=credit_note`, `original_invoice_id` required) or debit note. Never "cancel" a finalized number; a credit note of the full amount is the cancellation.
Numbering: series per legal entity + fiscal year (`26-27`, Apr-Mar) + series code; `app.next_invoice_number()` inside the finalising transaction (rollback releases the number: gapless). Max 16 chars.
Auto-finalise: restaurant bill on settle; hotel folio on check-out/close; deposit receipt as proforma/receipt voucher (REVIEW with CA whether an advance needs a tax invoice).

## 3. Folios (hotel)
- One master folio per stay (more via split). `folio_entries` is append-only: charges positive, payments/credits negative; balance = sum. Entry types: room_charge, tax, fb_charge, service, deposit, payment, refund, adjustment, no_show_fee, transfer.
- Room charge posting is done by night audit (one entry per night per room, unique on `(source_domain,source_id,entry_type)`). Restaurant "post to room": `postBillToRoom` creates `fb_charge` (+tax lines) with `source_domain='restaurant_bill'`, `source_id=bill_id`; second post is rejected by the unique index.
- Adjust = new reversing entry with `reverses_id`, reason, approver above threshold (tenant setting, default INR 2,000). Transfer = reversing entry + new entry in target folio.
- Check-out needs balance 0, or an explicit `settlement` option (`bill_to_company`, `pay_later_authorised`) with permission + audit. Closing a folio issues the tax invoice and locks the folio.

## 4. Payments
States: intent `created -> requires_action|pending -> captured | failed | cancelled | expired`; payment `captured -> partially_refunded -> refunded | disputed`.
Tenders: `online` (Razorpay), `cash`, `pos_card` (external terminal, reference only), `upi_manual` (reference only), `room_charge`, `voucher`.
Rules:
- Amount of an online intent = server-computed outstanding of the source (bill/folio/deposit). A partial amount may be requested but never more than outstanding. Source is locked against double intents: one live intent per source unless the first is cancelled/expired.
- Allocation (`payment_allocations`, append-only) ties a payment to a bill/folio/invoice/deposit; same payment can't be allocated twice to the same target (unique index).
- Overpayment is rejected; change given on cash is a `change_out` movement.
- Cash/manual tenders need an open `cash_shift` (one open shift per drawer). Shift close: cashier enters counted amount blind; variance != 0 needs reason and manager approval; closed shifts are immutable.
- Tips: `payments.tip_minor`, reported separately, not in invoice totals, not taxed.

## 5. Razorpay integration (verified against Razorpay docs, Dec 2026 — re-check before go-live)
Create order (server): amount in paise, currency INR, `receipt` = our intent id, notes with ids only (no PII); store `provider_order_id`. Return `key_id` + order id to the browser for hosted Checkout. No card data touches our servers (PCI SAQ A).
Checkout callback (`confirmCheckout`): browser sends `razorpay_order_id`, `razorpay_payment_id`, `razorpay_signature`. Verify `HMAC_SHA256(order_id + "|" + payment_id, key_secret)` in constant time. This only proves the callback is genuine; it does NOT finalise our state alone: set intent `pending` and fetch the payment via API (or wait for webhook) and confirm status `captured`, amount and currency match the intent.
Webhook (`POST /webhooks/razorpay`, no session):
1. Read the RAW body bytes. 2. Compute `HMAC_SHA256(raw_body, webhook_secret)` hex and compare in constant time with header `X-Razorpay-Signature` (webhook secret is the one configured in the dashboard, different from API key secret). 3. If invalid: store receipt `signature_valid=false`, respond 400, alert. 4. Dedupe on header `X-Razorpay-Event-Id` via `webhook_receipts` UNIQUE(provider,event_id); duplicate -> 200 + `ignored_duplicate`. 5. Resolve tenant via `provider_account_directory` (account id from payload `account_id`), never from request headers/body fields we do not verify. 6. Only then parse JSON; store minimal fields (order id, payment id, amount, currency, event type) + body sha256, not the raw body. 7. Process in a transaction: match `provider_order_id` -> intent; verify amount/currency equal intent (mismatch -> `rejected_mismatch`, alert, no state change); apply transition if it moves forward (ordering is not guaranteed: ignore stale/backwards events, `deferred_out_of_order` when the intent is unknown yet and retry via job). 8. Ack 200 in < 5 s; heavy work through outbox.
Events handled: `payment.captured`, `payment.failed`, `order.paid`, `refund.created`, `refund.processed`, `refund.failed`, `payment.dispute.*` (-> `disputed`, alert finance). Unknown events: store + ignore.
Refund: server calls refund API for a captured payment with our refund id in the `X-Refund-Idempotency` header (safe retries); amount <= refundable balance (DB trigger enforces the ceiling); status moves to `completed` only on `refund.processed` webhook. Partial refunds allowed (UPI/cards per gateway rules). Refunds of cash = `cash_movements.refund_out` with manager approval.
Retries/stuck: job every 5 min re-fetches intents `pending` > 10 min and refunds `processing` > 30 min; reconcile discrepancies into the exceptions queue (missing screen M02).
Keys: `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET` per tenant live in the secret manager (`payment_provider_accounts.secret_ref` points there). Test and live modes are separate rows; test-mode ids are rejected in prod.

## 6. Refund / cancellation / no-show / deposit policy
- Rate plan holds `deposit_bps`, `free_cancel_hours`, `late_cancel_penalty_bps`, `no_show_penalty_bps`; copied to `reservations.policy_snapshot`.
- Cancel before `arrival 14:00 property time - free_cancel_hours`: refund captured deposit in full. After: fee = `late_cancel_penalty_bps` of reservation total, capped at amount paid; remainder refunded (through refund approval if > tenant threshold).
- No-show: marked by staff or night audit when still not arrived at cutoff; fee = `no_show_penalty_bps` of the first night's room charge (REVIEW: first night vs whole stay). Posted as `no_show_fee` against deposit; excess deposit refunded.
- Deposit paid online is allocated to `reservation_deposit`; on check-in a transfer entry credits the folio (`deposit`, negative).
- All fee/refund maths run server-side from the snapshot, never from edited rates.

## 7. Split / merged bills (restaurant)
`splitBill` modes: by items (assign `order_item_id`s), equal (N parts; remainder paise to part 1), custom amounts. Allocations live in `bill_items`; DB trigger rejects over-allocation across live bills. Each child bill is taxed from its items; a payment settles one bill. Merge = new bill that supersedes voided children (only if all unsettled). Discount/tip/service-charge apply at bill level and are re-allocated on split. Settled bills are immutable.

## 8. Settlement and reconciliation
Import Razorpay settlement report -> `settlement_lines` (unique per settlement+payment). Match on `provider_payment_id`; fees and tax-on-fee are expense journal lines; unmatched lines -> exceptions. Day-end close (`dayend.close.execute`) refuses while: open cash shifts, open bills, pending intents older than 15 min, unsent night audit. Close writes `day_end_closes` (one per property/outlet/date) and posts revenue summary journals (phase 09).

## 9. SaaS subscription billing
Separate from guest billing (`subscription_invoices`). Plans are versioned data. Grace period after failed payment (plan setting), then feature restriction (read-only), never data deletion. Same Razorpay intent mechanics with `source_type=subscription`.

## 10. Test cases that must exist (phase 03 Done-when)
Webhook: bad signature, replay (same event id), out-of-order (refund before payment), amount mismatch, unknown order, valid captured; Checkout callback with tampered signature; double-click create-intent (idempotent); parallel refunds exceeding ceiling; refund after partial refund; cash shift variance; invoice numbering under 50 parallel finalisations (no gaps/duplicates); credit note > original rejected; tax rounding table tests; split bills with odd paise.
