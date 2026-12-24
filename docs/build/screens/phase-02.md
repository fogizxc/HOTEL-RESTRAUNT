# Screens: Phase 02 Platform & Subscription

Source HTML: `frontend/stitch-export/stitch_hospitalityos_design_system/<folder>/code.html` (open only if the digest is not enough). Status: CHANGE = build from design with changes listed; BUILD = as designed; DEFER; MISSING = no design exists, create it.

Generic change for every CHANGE screen ("[generic]"): Remove hard-coded sample data and ₹ strings; render money from integer minor units; replace Tailwind CDN + remote images with the built design system (FRONTEND.md); add loading/empty/error/denied states.

## /app/payment-methods-grace-period-entitlements  `payment_methods_grace_period_entitlements`
- list-detail | perm `billing.subscription.view` | api Subscription | CHANGE
- Digest: Sections: Payment Recovery, Grace Period & Module Entitlements; D6 · Hosted Payment Methods; D7 · Failed Invoice & Retry History | Columns: Invoice, Amount, Reason, Action | Actions: Retry Payment Now, Set Default, Update Payment Method via Hosted Portal, Pay via Hosted Link

## /app/plan-comparison-upgrade-add-ons  `plan_comparison_upgrade_add_ons`
- list-detail | perm `platform.plans.view` | api Platform | CHANGE
- Digest: Sections: Plan Comparison, Add-ons & Upgrade; D2 · Compare HospitalityOS Plans; D3 · Module Add-ons & Capacity Expansion; D4 · Proration & Effective Summary; Essential Single-Site; Growth Multi-Property; Enterprise Group | Actions: Monthly, Annual (Save 18%), Review Downgrade, Active Plan, Select Enterprise

## /org/business-overview  `business_overview_royal_hospitality_group`
- dashboard | perm `authenticated` | api System | CHANGE
- Digest: Sections: Business Overview; Hotel performance; Restaurant performance; Property performance comparison; Important alerts; Recent business activity | Columns: Property, Category, City, Modules, Staff, MTD Revenue (Demo), Alerts | Actions: close, dark_mode light_mode, menu, Export

## /org/modules-connected-workspaces  `modules_connected_workspaces_royal_hospitality_group`
- list-detail | perm `authenticated` | api System | CHANGE
- Digest: Sections: Modules & Connected Workspaces; Hotel PMS & Front Desk; Restaurant POS & Floor; Kitchen Display System; QR & Digital Ordering; Inventory, Finance & BI | Actions: Open workspace, Request access

## /org/plan-usage-limits  `plan_usage_limits_royal_hospitality_group`
- list-detail | perm `billing.subscription.view` | api Subscription | CHANGE
- Digest: Sections: Plan Usage & Quotas

## /org/setup-checklist  MISSING M12: Guides a new tenant to a usable state.
- list-detail | perm `org.tenant.manage` | api - | MISSING

## /org/subscription-billing  `subscription_billing_royal_hospitality_group`
- list-detail | perm `billing.subscription.view` | api Subscription | CHANGE
- Digest: Sections: Subscription & Billing; HospitalityOS Enterprise; Payment & GSTIN; Invoice history | Columns: Invoice #, Billing Period, Subtotal, GST (18%), Total Paid, Status | Actions: Update payment method

## /org/support-centre  `support_centre_royal_hospitality_group`
- list-detail | perm `support.tickets.view` | api Support | CHANGE
- Digest: Sections: Support Centre; Your organisation tickets; Dedicated Account Desk | Columns: Ticket ID, Subject, Property, Status, Updated (IST) | Actions: + New support ticket

## /platform/announcements-communications  `announcements_communications_super_admin`
- list-detail | perm `platform.announcements.view` | api Platform | CHANGE
- Digest: Sections: Announcements & Communications; Quick composer | Columns: Title, Type, Audience, Status, Read rate | Actions: dark_mode light_mode, + New announcement, Schedule & preview | Inputs: Write clear, concise notice...

## /platform/audit-logs  `audit_logs_super_admin`
- report-table | perm `audit.events.view` | api Audit | CHANGE
- Digest: Sections: Audit Logs | Columns: Event ID, Timestamp (IST), Administrator, Action, Organisation, Previous → New, Outcome

## /platform/billing-transactions  `billing_transactions_super_admin`
- list-detail | perm `platform.tenants.view` | api Platform | CHANGE
- Digest: Sections: SaaS Billing & Transactions; Confirm SaaS refund — TXN-88401 | Columns: Transaction ID, Organisation, Invoice, Amount, Provider, Date (IST), Status, Action | Actions: dark_mode light_mode, Refund, Retry, Cancel, Approve & issue refund

## /platform/customer-support  `customer_support_super_admin`
- list-detail | perm `support.tickets.view` | api Support | CHANGE
- Digest: Sections: Customer Support; Autopay mandate failed on renewal | Columns: Ticket, Organisation, Category, Priority, Status | Actions: dark_mode light_mode

## /platform/global-settings  `global_settings_super_admin`
- settings-form | perm `org.tenant.view` | api Tenancy | CHANGE
- Digest: Sections: Global Settings; A. Platform Identity & Regional Defaults; B. Subscription & Security Defaults | Actions: dark_mode light_mode, Save global settings

## /platform/module-feature-control  `module_feature_control_super_admin`
- list-detail | perm `platform.entitlements.override` | api Platform | CHANGE
- Digest: Sections: Module & Feature Control; Feature dependency chains; Entitlement matrix (Hotel, Restaurant & Shared); Feature change history; Configure feature override | Columns: Feature, Parent module, Purchased entitlement, Effective status, Usage limit, Last modified, Override, Previous, New | Actions: dark_mode light_mode, Configure, Edit, Enable, Cancel, Confirm & apply

## /platform/notifications-account-settings  `notifications_account_settings_super_admin`
- settings-form | perm `authenticated` | api Notifications | CHANGE
- Digest: Sections: Notifications & Account Settings; Notification centre; Administrator security summary | Actions: dark_mode light_mode, Mark all as read, Revoke other sessions, Secure logout

## /platform/organisation-onboarding  `organisation_onboarding_super_admin`
- wizard | perm `org.tenant.view` | api Tenancy | CHANGE
- Digest: Sections: Onboard new organisation; Step 1 — Organisation information; Step 2 — Business configuration; Step 3 — Initial property & outlet setup; Step 4 — Subscription configuration; Step 5 — Module entitlements & dependencies; Hotel Features | Actions: dark_mode light_mode, 1 Organisation, 2 Business, 3 Properties, 4 Subscription, 5 Modules, 6 Limits

## /platform/organisations  `organisations_super_admin`
- list-detail | perm `org.tenant.view` | api Tenancy | CHANGE
- Digest: Sections: Organisations; Organisation; Suspend organisation | Columns: Organisation, Org ID, Primary owner, Configuration, Props, Plan & expiry, Account status, Actions | Actions: close, Overview expand_more, Organisations expand_more, Subscriptions & Revenue expand_more, dark_mode light_mode, menu, download Export CSV | Inputs: Search name, ID, owner, email, phone...

## /platform/plans-pricing  `plans_pricing_super_admin`
- list-detail | perm `platform.plans.view` | api Platform | CHANGE
- Digest: Sections: Plans & Pricing; Starter; Professional; Business; Enterprise; Plan Builder (creates new version) | Actions: dark_mode light_mode, + Create plan, Edit, Cancel, Save plan version

## /platform/platform-administrators  `platform_administrators_super_admin`
- list-detail | perm `iam.roles.view` | api Access | CHANGE
- Digest: Sections: Platform Administrators; Administrator Access Change — Priya Nair | Columns: Administrator, Email, Role, MFA status, Last login, Status, Actions | Actions: dark_mode light_mode, + Invite administrator, Inspect, Modify access, Cancel, Confirm role change

## /platform/platform-health  `platform_health_super_admin`
- list-detail | perm `platform.tenants.view` | api Platform | CHANGE
- Digest: Sections: Platform Health

## /platform/platform-overview  `platform_overview_super_admin`
- dashboard | perm `authenticated` | api System | CHANGE
- Digest: Sections: Platform Overview; Ecosystem scale; Active subscriptions; Recurring revenue; Revenue analytics; Subscription distribution | Columns: Organisation, Owner, Business type, Properties, Modules, Plan, Registered, Status, Actions | Actions: close, Overview expand_more, Organisations expand_more, Subscriptions & Revenue expand_more, Platform Operations expand_more, Security & Config expand_more, dark_mode light_mode

## /platform/properties-directory  `properties_directory_super_admin`
- list-detail | perm `org.properties.view` | api Tenancy | CHANGE
- Digest: Sections: Properties Directory | Columns: Property, Property ID, Organisation, City, Category, Outlets / Rooms, Status, Action | Actions: dark_mode light_mode | Inputs: Search property name or ID...

## /platform/security-centre  `security_centre_super_admin`
- list-detail | perm `platform.tenants.view` | api Platform | CHANGE
- Digest: Sections: Security Centre; Recent security events | Columns: Event, Target, Source IP (masked), Time (IST), Severity | Actions: dark_mode light_mode

## /platform/subscription-management  `subscription_management_super_admin`
- list-detail | perm `billing.subscription.view` | api Subscription | CHANGE
- Digest: Sections: Subscription Management; Plan change comparison — Urban Plate Restaurants | Columns: Subscription ID, Organisation, Plan, Modules, Interval, Amount, Renewal date, Status, Action | Actions: dark_mode light_mode, Change plan / Override, Manage, Extend grace, Extend trial, Cancel, Confirm plan change
