# Screens: Phase 09 Finance & Accounting

Source HTML: `frontend/stitch-export/stitch_hospitalityos_design_system/<folder>/code.html` (open only if the digest is not enough). Status: CHANGE = build from design with changes listed; BUILD = as designed; DEFER; MISSING = no design exists, create it.

Generic change for every CHANGE screen ("[generic]"): Remove hard-coded sample data and ₹ strings; render money from integer minor units; replace Tailwind CDN + remote images with the built design system (FRONTEND.md); add loading/empty/error/denied states.

## /finance/accounts-payable-supplier-bills  `accounts_payable_supplier_bills`
- list-detail | perm `fin.ap.view` | api Accounting | CHANGE
- Digest: Sections: Accounts Payable, Supplier Bills & Payment Batches | Columns: Supplier & Bill #, PO / GRN Ref, Due Date, Billed (₹), Outstanding, 3-Way Match, Action | Actions: Create Payment Batch, Queue Pay

## /finance/accounts-receivable-corporate-invoices  `accounts_receivable_corporate_invoices`
- list-detail | perm `reports.finance.view` | api Reports | CHANGE
- Digest: Sections: Accounts Receivable, Corporate Invoices & Receipts | Columns: Customer / Corporate Account, Invoice #, Due Date, Original, Received, Balance, Status | Actions: Record Receipt, + Create Corporate Invoice

## /finance/audit-financial-history  `audit_financial_history`
- report-table | perm `audit.events.view` | api Audit | CHANGE
- Digest: Sections: Audit & Financial History (Read-Only) | Columns: Event ID & Time, User, Action, Document / Account, Previous → New, Approval

## /finance/bank-payment-gateway-reconciliation  `bank_payment_gateway_reconciliation`
- report-table | perm `fin.bank.view` | api Bank | CHANGE
- Digest: Sections: Bank Statement & Payment Gateway Reconciliation; Left: Imported Bank Statement (HDFC); Right: Book Ledger & Gateway Settlement | Actions: Import Bank Statement, Create Receipt

## /finance/cash-flow-statement-report-library  `cash_flow_statement_report_library`
- report-table | perm `reports.finance.view` | api Reports | CHANGE
- Digest: Sections: Cash Flow Statement & Financial Report Library; Cash Flow Statement (Nov 2026); Financial Report Library | Actions: Export Report Pack

## /finance/chart-of-accounts-accounting-periods  `chart_of_accounts_accounting_periods`
- list-detail | perm `fin.accounts.view` | api Accounting | CHANGE
- Digest: Sections: Chart of Accounts & Accounting Periods | Columns: Code, Account Name, Type & Category, Normal Balance, Current Balance, Posting | Actions: + Create Account, All (84), Assets, Liabilities, Equity, Income, Expenses

## /finance/double-entry-journal-management  `double_entry_journal_management`
- list-detail | perm `fin.journals.view` | api Accounting | CHANGE
- Digest: Sections: Double-Entry Journal Management; JRN-2026-4419; Journal Register | Columns: Account, Property & Department, Line Description, Debit (₹), Credit (₹), Journal #, Date, Description & Source, Debit = Credit | Actions: Create Reversal, Post Balanced Journal

## /finance/finance-approvals-mobile  `finance_approvals_mobile`
- mobile | perm `fin.journals.view` | api Accounting | CHANGE
- Digest: Sections: Finance Approvals; Pending Your Approval (3); Metro Cash & Carry; JRN-2026-4419 · Utilities | Actions: Hold, Approve Pay, Post to General Ledger

## /finance/finance-settings-policies-integrations  `finance_settings_policies_integrations`
- settings-form | perm `integrations.connections.view` | api Integrations | CHANGE
- Digest: Sections: Finance Settings, Policies, Numbering & Integrations; Document Numbering Formats (Per Legal Entity); Effective-Dated Accounting Policies; Connected Domain Event Feeds (Idempotent Sync) | Columns: Source Domain, Events Synced, Last Sync, Pending / Failed, Status | Actions: Save Configuration

## /finance/financial-approval-centre  `financial_approval_centre`
- list-detail | perm `fin.journals.view` | api Accounting | CHANGE
- Digest: Sections: Financial Approval Centre | Columns: Request ID, Type & Policy, Requester & Property, Amount, Stage, Decision | Actions: Approve, Post, Escalate

## /finance/financial-budgets-cost-centres  `financial_budgets_cost_centres`
- list-detail | perm `fin.budgets.view` | api Budgets | CHANGE
- Digest: Sections: Financial Budgets & Cost Centres | Columns: Cost Centre, Approved Budget, Actual Spend, Committed (Open PO), Variance, Status | Actions: + Revise Budget

## /finance/financial-overview-finance-accounts  `financial_overview_finance_accounts`
- dashboard | perm `reports.finance.view` | api Reports | CHANGE
- Digest: Sections: Financial Overview; Revenue Performance (Deduplicated); Expense Overview (MTD); Cash Flow & Liquidity; Receivables & Payables; Financial Control Alerts | Columns: Time (IST), Event / Journal, Source Domain, Property, Amount, Posting Status

## /finance/fixed-assets-depreciation  `fixed_assets_depreciation`
- list-detail | perm `fin.fixed_assets.view` | api Assets | CHANGE
- Digest: Sections: Fixed Asset Register & Depreciation Run | Columns: Asset ID & Name, Property, Method & Life, Purchase Cost, Nov Depr., Net Book Value | Actions: Post Nov Depreciation Journal

## /finance/general-ledger-trial-balance  `general_ledger_trial_balance`
- report-table | perm `fin.journals.view` | api Accounting | CHANGE
- Digest: Sections: General Ledger & Trial Balance; Trial Balance Integrity Check (Nov 2026) | Columns: Date, Journal #, Source Reference, Property · Dept, Debit (₹), Credit (₹), Running Bal (₹)

## /finance/gst-tax-management  `gst_tax_management`
- list-detail | perm `reports.gst.view` | api Reports | CHANGE
- Digest: Sections: GST & Tax Management (India Configuration) | Columns: Source Domain, Configured Tax Rule, Taxable Value, CGST, SGST, IGST, Reconciliation | Actions: Export Tax Working
- Change: GST summary/export only. E-invoice (IRN) is out of v1 (DECISIONS D-18, REVIEW with CA). [generic]

## /finance/operational-expenses-employee-claims  `operational_expenses_employee_claims`
- list-detail | perm `reports.finance.view` | api Reports | CHANGE
- Digest: Sections: Operational Expenses & Employee Claims | Columns: Expense / Claim ID, Description & Category, Property · Cost Centre, Payee / Employee, Amount (incl. Tax), Approval Status | Actions: + Record Expense
- Change: No expense_claims table: add in phase 09 SCHEMA_ADDITIONS before building. [generic]

## /finance/p-l-balance-sheet-property-profitability  `p_l_balance_sheet_property_profitability`
- list-detail | perm `org.properties.view` | api Tenancy | CHANGE
- Digest: Sections: Profit & Loss, Balance Sheet & Property Profitability; Profit & Loss Statement (MTD); Balance Sheet (As of 23 Nov 2026) | Columns: Property, Revenue, Direct COGS, Operating Exp, Operating Profit, Margin % | Actions: Export Financial Pack
