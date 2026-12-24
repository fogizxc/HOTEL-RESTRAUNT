# DATA PROTECTION

Not legal advice. Items marked REVIEW need counsel before go-live.

## India (DPDP Act 2023 + DPDP Rules 2025)
Rules were notified in November 2025 with phased commencement; most data-fiduciary duties (notice, consent, security safeguards, breach intimation, erasure, grievance) apply about 18 months later, around May 2027 — confirm exact dates and the Significant Data Fiduciary position with counsel (REVIEW). Roles: each hotel/restaurant tenant is the **data fiduciary** for its guests/employees; HospitalityOS is a **data processor** (contract/DPA with tenants needed) and a fiduciary for its own platform users/billing contacts.
Product obligations built in:
1. **Notice + consent**: plain-language notice at collection (booking, OTP login, QR order, portal), versioned (`notice_version`), purpose-specific consent for marketing per channel, withdrawal as easy as giving (`customer_consents`, append-only). Service delivery (booking, billing, legal records) rests on contract/legal grounds, not marketing consent.
2. **Minimise**: collect only fields the screen needs; ID documents only when the property enables it and local law requires; no ID photos by default.
3. **Purpose + retention**: `delete_after` on ID documents/employee documents; retention table in DECISIONS.md; scheduled purge jobs (phase 12).
4. **Data principal rights**: access, correction, erasure, grievance, nomination via `data_subject_requests` with due dates and audit (phase 10, screen M11, guest portal).
5. **Security safeguards**: encryption, access control, logging, backups (CONTROLS.md); processor sub-contractors listed.
6. **Breach**: INCIDENT_RESPONSE.md; notify tenants immediately; board/principal notification duties per Rules (REVIEW exact timelines, detailed report window).
7. **Children**: bookings may include minors; store only name/age band needed; no marketing to under-18; verifiable guardian consent rules apply to processing children's data (REVIEW).
8. **Cross-border**: default hosting in India (D-12); any foreign processor (email/SMS/analytics) listed and covered by contract (REVIEW).
9. **Grievance officer** contact is a tenant setting shown in portal/privacy notice; platform has its own.

## Data classes
| Class | Examples | Storage | Visible to | Retention |
|---|---|---|---|---|
| Public | menu, hotel description | plain | all | n/a |
| Internal | rooms, rates, orders | plain | by RBAC | per ledger rules |
| Personal | guest name, phone, email, preferences | plain columns, RLS; phone/email hashed copies for identity links | roles with `crm.*`/`hotel.*` | life of relationship; erasure on request except legal records |
| Sensitive personal | ID numbers, bank account, PAN, TOTP secrets | app-level envelope encryption (AES-256-GCM, KMS data keys), last4 shown | narrow roles, every read audited | ID docs 12 months after checkout (REVIEW); employee records per labour/tax law (REVIEW) |
| Financial | invoices, payments, ledgers | plain, append-only | finance roles | 8 years (REVIEW) |
| Secrets | gateway keys, API keys | secret manager only | none (by reference) | rotate |

## ID documents (guest registration)
- Collect per property setting; capture number (encrypted), type, optional image (`file_objects` class `id_document`, private bucket, scan, 5-min signed URL, download audited).
- UI shows last4 only; reveal requires `hotel.guest_documents.view` + reason + audit (sensitive permission).
- Passport/visa numbers: same pipeline; no copying into notes, logs, emails, exports, search indexes or analytics.
- Auto-delete at `delete_after`; erasure request removes unless a legal duty applies (record the duty).

## Card and UPI data
Never stored, processed or logged by us. Razorpay hosted Checkout collects instruments; we store gateway order/payment ids, method type, last4/brand only if the gateway returns them. PCI scope target: SAQ A. VPAs and card numbers must not appear in logs, audit, support tickets, exports (redaction tests).

## Employees
Payroll, bank, PAN, ID: HR roles only; payslip PDFs private; managers see attendance/leave of their team only; biometric templates never stored (D-27).

## Logging and analytics
No PII in logs/metrics/traces; user ids and hashed tenant ids only. Product analytics (if added) is event-name + ids, consent-gated, no free text, hosted in India or contract-covered.

## Test data
Synthetic only: emails `*@example.test`, phones `+91 00000 000xx`, names from a fake generator, GSTIN-format fakes. Never copy production data to non-production. Seed scripts assert the environment.

## Backups and erasure
Backups contain erased data until they expire (<= 35 days): document this in the notice; restores re-apply a deletion ledger (`data_subject_requests` completed after backup time) before the system is opened.
