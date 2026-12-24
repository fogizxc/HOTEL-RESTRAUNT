# Screens: Phase 10 CRM, Loyalty & Guest Portal

Source HTML: `frontend/stitch-export/stitch_hospitalityos_design_system/<folder>/code.html` (open only if the digest is not enough). Status: CHANGE = build from design with changes listed; BUILD = as designed; DEFER; MISSING = no design exists, create it.

Generic change for every CHANGE screen ("[generic]"): Remove hard-coded sample data and ₹ strings; render money from integer minor units; replace Tailwind CDN + remote images with the built design system (FRONTEND.md); add loading/empty/error/denied states.

## /crm/corporate-business-accounts  `crm_11_corporate_business_accounts`
- list-detail | perm `crm.customers.view` | api CRM | CHANGE
- Digest: Sections: Corporate & Business Customers; Active Business Accounts | Columns: Organisation, Primary Contact, Contract / Tariff Ref, Linked Guests, Account Manager, Billing Permission | Actions: + Add Corporate Account
- Change: Needs corporate_accounts + credit terms tables (phase 10 SCHEMA_ADDITIONS); AR page depends on it. [generic]

## /crm/crm-settings-privacy-data  `crm_15_crm_settings_privacy_data`
- settings-form | perm `privacy.requests.view` | api Privacy | CHANGE
- Digest: Sections: CRM Settings, Privacy & Data Migration; Privacy & Retention Governance; Messaging & Analytics Integrations; Customer Privacy Requests (Access, Correction & Erasure) | Columns: Request ID, Customer, Type, Source, Status | Actions: Import CSV / JSON, Save Settings

## /crm/customer-directory  `crm_02_customer_directory`
- list-detail | perm `crm.customers.view` | api CRM | CHANGE
- Digest: Sections: Organisation Customer Directory; Customer Profiles (18,420) | Columns: Customer, Contact (Masked), Classification, Last Interaction, Visits, Loyalty & Membership, Consent, Profile | Actions: Export (Permitted), + Create Customer

## /crm/customer-relationships-overview  `crm_01_customer_relationships_overview`
- dashboard | perm `crm.customers.view` | api CRM | CHANGE
- Digest: Sections: Customer Relationships; Retention & Lifetime Value (90-Day Window); Loyalty & Campaign Snapshot (Nov 2026); Recommended Actions; Recent Unified Customer Activity | Columns: Time, Customer, Event, Property / Source

## /crm/feedback-cases-consent  `crm_09_feedback_cases_consent`
- list-detail | perm `privacy.requests.view` | api Privacy | CHANGE
- Digest: Sections: Feedback, Complaints, Recovery & Consent; Active Complaints & Guest Recovery (11 Open); Customer Consent & Suppression Registry | Columns: Case ID, Customer & Property, Category, Recovery Proposal, Status, Customer, Purpose, Channel, Source & Timestamp | Actions: + Log Support Case

## /crm/guest-feedback  `guest_feedback_royal_grand_hotel_pms`
- list-detail | perm `authenticated` | api System | CHANGE
- Digest: Actions: Create follow-up

## /crm/identity-linking-duplicates  `crm_04_identity_linking_duplicates`
- list-detail | perm `crm.customers.view` | api CRM | CHANGE
- Digest: Sections: Identity Linking & Duplicate Review; Verified Identity Registry | Columns: Identity Type, Masked Value, Linked Profile, Verification Source, Status | Actions: Keep Separate, Request Verification, Confirm & Merge

## /crm/loyalty-points-ledger  `crm_06_loyalty_points_ledger`
- report-table | perm `crm.loyalty.view` | api Loyalty | CHANGE
- Digest: Sections: Loyalty & Rewards; Loyalty Tier Distribution; Active Reward Catalogue (Panel 07 Stock Synced); Traceable Points Transaction Ledger | Columns: Txn ID, Customer, Type, Source Ref, Pts In / Out, Status | Actions: + Create Reward, Redeem for Guest

## /crm/loyalty-rules-integrity  `crm_12_loyalty_rules_integrity`
- settings-form | perm `crm.loyalty.view` | api Loyalty | CHANGE
- Digest: Sections: Loyalty Programmes, Earning Rules & Integrity; Active Earning & Reversal Rules (Royal Rewards); Loyalty Account Integrity & Anomaly Alerts | Columns: Rule Name, Trigger, Calculation, Refund / Cancel Policy, State, Alert ID, Account, Observed Signal, Assigned Reviewer | Actions: + New Earning Rule

## /crm/marketing-automation  `crm_08_marketing_automation`
- list-detail | perm `crm.campaigns.view` | api Marketing | CHANGE
- Digest: Sections: Marketing Campaigns & Automation; Active Journey: First QR Visit → Loyalty Welcome; Campaign Performance & Compliance | Columns: Campaign, Channel, Eligible Consented, Excluded / Suppressed, Delivered, Attributed (14d) | Actions: + Create Campaign

## /crm/memberships-renewals  `crm_07_memberships_renewals`
- list-detail | perm `crm.loyalty.view` | api Loyalty | CHANGE
- Digest: Sections: Memberships, Plans & Renewals; Premium Dining; Family Hospitality; Corporate Privilege; Membership Subscribers & Renewal Queue | Columns: Member, Plan, Valid Until, Payment Ref (Finance), Membership State, Action | Actions: + Create Plan, Send Renewal Link, Retry Link

## /crm/mobile-crm-loyalty  `crm_10_mobile_crm_loyalty`
- mobile | perm `crm.loyalty.view` | api Loyalty | CHANGE
- Digest: Sections: Guest CRM Lookup; Kabir Malhotra; Manager Follow-up Queue

## /crm/privacy-requests  MISSING M11: Access/erasure/grievance tracking with due dates.
- list-detail | perm `privacy.requests.view` | api - | MISSING

## /crm/promotions-coupons  `crm_13_promotions_coupons`
- list-detail | perm `crm.campaigns.view` | api Marketing | CHANGE
- Digest: Sections: Promotions & Coupons; Coupon & Voucher Directory | Columns: Code, Offer, Applicable Scope, Min Spend / Cap, Usage, Status | Actions: Generate Bulk Unique, + Create Coupon
- Change: Needs coupons/promotions tables; POS discounts must reuse the same rules (phase 10 SCHEMA_ADDITIONS). [generic]

## /crm/segmentation-retention  `crm_05_segmentation_retention`
- list-detail | perm `crm.campaigns.view` | api Marketing | CHANGE
- Digest: Sections: Customer Segmentation & Retention Intelligence; Segment Builder — Frequent Diners (Dynamic); Active Customer Segments | Columns: Segment Name, Mode, Profiles, Consented, Avg. LTV (Rev) | Actions: + New Segment

## /crm/surveys-communication-centre  `crm_14_surveys_communication_centre`
- list-detail | perm `crm.campaigns.view` | api Marketing | CHANGE
- Digest: Sections: Surveys, CSAT & Communication Centre; Published Surveys; Communication Centre Log | Columns: Customer, Channel & Type, Template / Ref, Status | Actions: + Create Survey
- Change: Survey builder out of v1; keep feedback_records capture only. [generic]

## /crm/unified-customer-profile  `crm_03_unified_customer_profile`
- detail | perm `crm.customers.view` | api CRM | CHANGE
- Digest: Sections: Kabir Malhotra CRM-10482; Hotel Stay History (Panel 03 PMS Ref); Restaurant & Room Service History (Panel 04 POS Ref); Verified Guest Preferences; Unified Customer Activity Timeline | Columns: Reservation, Property & Room, Dates, Status, Order Ref, Outlet & Channel, Date, Amount Ref | Actions: Add Follow-up, Send Permitted Message

## /g/guest-account-stays-privacy  `guest_account_stays_privacy`
- list-detail | perm `guest:otp` | api Guest Portal | CHANGE
- Digest: Sections: Royal Grand Hotel · Meerut; Recent Dining & Room Orders; Communication & Privacy Controls | Actions: Sign Out, Modify Dates, Request Cancellation, Request My Data Export, Request Account Deletion

## /g/loyalty-rewards-guest-services  `loyalty_rewards_guest_services`
- list-detail | perm `guest:otp` | api Guest Portal | CHANGE
- Digest: Sections: Guest Self-Service & Support; Your Recent Requests | Actions: Redeem, Extra Towels / Linen, Room Cleaning, Report Room Issue, Ask Late Check-out, Submit Guest Request | Inputs: e.g. 2 bath towels please, Room 204

## /g/membership-plans-benefits  `membership_plans_benefits`
- list-detail | perm `guest:otp` | api Guest Portal | CHANGE
- Digest: Sections: Royal Dining & Stay Pass; Compare Membership Tiers; Royal Circle Gold; Royal Circle Platinum | Actions: Renew Early (Hosted Pay), Upgrade to Platinum
