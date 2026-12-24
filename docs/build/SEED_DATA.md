# SEED DATA (synthetic only; `db/seed/`, created in phase 01 slice 1 and extended per phase)

Environments: seeds refuse to run unless `APP_ENV` is `local|ci|staging`.
Fixture tenants: `acme-hotels` (2 properties: city hotel 40 rooms + resort 25 rooms, 2 restaurants, 1 bar) and `bistro-only` (restaurant only, tests entitlement gating) and `intruder` (a third tenant used only by isolation tests).
Per tenant: owner, manager, front desk, cashier, waiter, chef, housekeeper, accountant users (emails `<role>@<tenant>.example.test`, passwords from env, TOTP secret fixed for tests only); chart of accounts + posting rules + tax codes (rates entered as TEST values clearly named `TEST-5`, `TEST-18`, not statutory claims); 3 room types, rate plans (flexible, non-refundable with deposit), 90 days of rates/inventory; 60-item menu with modifiers, 2 stations; 40 inventory items with recipes for 10 dishes; 20 customers with fake phones `+91 00000 000NN`; sample reservations in every status; one closed night audit; sample invoices, payments, refunds.
Determinism: fixed UUIDs and fixed clock (`2027-01-15T10:00:00+05:30`) so tests are repeatable.
Never: real names, phones, emails, GSTINs, ID numbers or production dumps.
