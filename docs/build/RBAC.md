# RBAC

Permission key = `domain.resource.action` (3-4 dotted lowercase segments). Source of truth for keys: `x-permission` in `openapi/openapi.yaml`; seeded by `schema/seed_permissions.sql`; full role x key grid in `rbac_matrix.csv` (use it to seed `role_permissions` per tenant).

## Rules

1. Server resolves permissions from `membership_role_assignments` for (user, tenant, scope). Browser-sent role/permission/tenant/property values are ignored.
2. Scope: a role is granted at tenant, property, outlet or department scope. Property/outlet scope narrows `app.property_ids` for RLS and is re-checked in the service layer.
3. Effective permission = union of role permissions at matching scope, minus tenant entitlement denials (plan/feature flags), minus suspended membership.
4. Sensitive permissions (`sensitive=Y` in the CSV) require MFA-verified session; `S`-flagged operations (`x-step-up`) also require step-up within 10 min.
5. Maker-checker (enforced in DB where possible): refund requester != approver; PO creator != approver; payroll preparer != approver; manual journal creator != poster; requisition requester != approver.
6. Guests are not users: guest/QR capabilities carry fixed scopes (`guest:otp`, `guest:qr`) and can only touch their own customer, stay or table session.
7. `platform_admin` never reads tenant business tables. Support access = time-boxed grant + audit event + tenant notification.
8. Default for any new permission: granted to `org_owner` only until the owner assigns it.

## Roles (system roles, seeded per tenant; tenants may add custom roles)

- `platform_admin`: SaaS operator. Platform tables only; no tenant business data. Support access is time-boxed and audited.
- `org_owner`: Tenant owner. Everything in the tenant incl. subscription.
- `org_admin`: Delegated admin. No refund approval, journal posting, payroll approval or subscription changes.
- `property_manager`: General manager of assigned properties.
- `front_desk`: Reception: reservations, check-in/out, folios, payments.
- `reservations_agent`: Reservations/sales desk (no check-in/out, no folio).
- `housekeeping_supervisor`: Housekeeping lead.
- `housekeeper`: Room attendant (mobile).
- `maintenance_tech`: Maintenance technician.
- `restaurant_manager`: Outlet manager.
- `cashier`: Billing counter.
- `waiter`: Floor staff.
- `kitchen_chef`: Kitchen/KDS operator.
- `inventory_manager`: Inventory and procurement lead.
- `store_keeper`: Stores.
- `purchaser`: Purchasing.
- `accountant`: Finance team.
- `hr_manager`: HR lead.
- `marketing_manager`: CRM/marketing.
- `auditor`: Read-only. No ID documents, payroll or secrets.

## Domain matrix (A=all keys in domain, M=view+manage/operate but not sensitive approvals, V=view only, ·=none)

| domain | keys | plat | owner | admin | pmgr | fdesk | resv | hksup | hk | mtech | rmgr | cash | wait | chef | invm | store | purch | acct | hr | mktg | audit |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| org | 10 | · | A | A | V | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | V |
| iam | 6 | · | A | M | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | V |
| audit | 1 | · | A | A | A | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | A |
| files | 3 | · | A | A | A | A | · | · | · | · | · | · | · | · | · | · | · | A | A | · | V |
| platform | 9 | A | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · |
| billing | 20 | · | A | M | M | M | · | · | · | · | M | M | · | · | · | · | · | M | · | · | V |
| support | 2 | V | A | A | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | V |
| cash | 5 | · | A | M | A | M | · | · | · | · | A | M | · | · | · | · | · | V | · | · | V |
| dayend | 3 | · | A | V | A | · | · | · | · | · | A | · | · | · | · | · | · | V | · | · | V |
| reports | 15 | · | A | M | V | · | · | · | · | · | V | · | · | · | V | · | · | M | V | V | V |
| hotel | 31 | · | A | M | A | M | M | V | · | · | V | · | · | · | · | · | · | · | · | · | V |
| crm | 20 | · | A | M | M | M | M | · | · | · | · | · | · | · | · | · | · | · | · | A | V |
| pos | 27 | · | A | M | A | · | · | · | · | · | A | M | M | M | · | · | · | · | · | · | V |
| kitchen | 6 | · | A | A | A | · | · | · | · | · | A | · | · | M | · | · | · | · | · | · | V |
| hk | 8 | · | A | A | A | V | · | A | M | V | · | · | · | · | · | · | · | · | · | · | V |
| maint | 6 | · | A | A | A | · | · | M | · | A | · | · | · | · | · | · | · | · | · | · | V |
| inv | 17 | · | A | M | A | · | · | · | · | · | V | · | · | M | A | M | M | · | · | · | V |
| proc | 7 | · | A | M | A | · | · | · | · | · | · | · | · | · | A | M | M | · | · | · | V |
| fin | 18 | · | A | M | · | · | · | · | · | · | · | · | · | · | · | · | · | A | · | · | V |
| privacy | 3 | · | A | V | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | V | V |
| hr | 17 | · | A | M | V | · | · | · | · | · | · | · | · | · | · | · | · | · | A | · | V |
| imports | 3 | · | A | M | · | · | · | · | · | · | · | · | · | · | · | · | · | M | · | · | V |
| integrations | 5 | · | A | M | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · | · |

Abbreviations: plat=platform_admin, owner=org_owner, admin=org_admin, pmgr=property_manager, fdesk=front_desk, resv=reservations_agent, hksup=housekeeping_supervisor, hk=housekeeper, mtech=maintenance_tech, rmgr=restaurant_manager, cash=cashier, wait=waiter, chef=kitchen_chef, invm=inventory_manager, store=store_keeper, purch=purchaser, acct=accountant, hr=hr_manager, mktg=marketing_manager, audit=auditor

## Sensitive keys (48)

`iam.users.reset_mfa`, `iam.roles.manage`, `iam.users.invite`, `audit.events.view`, `platform.tenants.suspend`, `platform.entitlements.override`, `platform.support.access`, `billing.subscription.manage`, `billing.invoices.finalize`, `billing.invoices.credit_note`, `billing.refunds.request`, `billing.refunds.approve`, `billing.gateway.manage`, `cash.shifts.approve_variance`, `dayend.close.execute`, `dayend.close.reopen`, `hotel.inventory.manage`, `hotel.folios.post`, `hotel.folios.adjust`, `hotel.folios.close`, `crm.customers.merge`, `hotel.guest_documents.view`, `hotel.guest_documents.manage`, `pos.orders.void`, `pos.bills.discount`, `pos.bills.service_charge`, `pos.bills.void`, `pos.qr.manage`, `inv.stock.adjust`, `inv.counts.approve`, `proc.requisitions.approve`, `proc.orders.approve`, `fin.periods.manage`, `fin.periods.close`, `fin.journals.post`, `fin.ap.approve`, `crm.loyalty.redeem`, `crm.loyalty.adjust`, `crm.campaigns.send`, `privacy.requests.manage`, `privacy.requests.complete`, `hr.leave.approve`, `hr.payroll.prepare`, `hr.payroll.approve`, `reports.exports.create`, `imports.jobs.apply`, `integrations.connections.manage`, `integrations.api_clients.manage`
