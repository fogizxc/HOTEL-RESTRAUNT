# Screens: Phase 12 Reports, BI & Integrations

Source HTML: `frontend/stitch-export/stitch_hospitalityos_design_system/<folder>/code.html` (open only if the digest is not enough). Status: CHANGE = build from design with changes listed; BUILD = as designed; DEFER; MISSING = no design exists, create it.

Generic change for every CHANGE screen ("[generic]"): Remove hard-coded sample data and ₹ strings; render money from integer minor units; replace Tailwind CDN + remote images with the built design system (FRONTEND.md); add loading/empty/error/denied states.

## /app/import-export-form-validation-states  `import_export_form_validation_states`
- state-page | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Sections: Bulk Import / Export Lifecycle & Form Validation States; E8 · Bulk Import & Export Lifecycle | Columns: Row, Column, Issue | Actions: Import 237 Valid Rows, Download Error CSV, Discard Unsaved Changes, Save & Validate

## /bi/business-intelligence-overview  `business_intelligence_overview`
- dashboard | perm `reports.operations.view` | api Reports | CHANGE
- Digest: Sections: Business Intelligence Overview; Revenue Breakdown (Deduplicated · Panel 08); Domain Performance Summary; Property Performance (Comparable Scope); Cross-Domain Alerts | Columns: Property, Type, Net Revenue, Occupancy, F&B Sales, Op Margin | Actions: Export Executive Report

## /bi/channel-manager  MISSING M10: Adapter UI for later phase; not in specs as a page.
- list-detail | perm `integrations.channel_manager.sync` | api - | MISSING

## /bi/cross-property-outlet-comparison  `cross_property_outlet_comparison`
- list-detail | perm `org.properties.view` | api Tenancy | CHANGE
- Digest: Sections: Cross-Property & Outlet Comparison; Hotel Properties Peer Comparison (PMS + Finance); Restaurant Outlets Peer Comparison (POS + KDS + Inventory) | Columns: Metric, Royal Grand · Meerut (140 Rms), Royal Business · Delhi (100 Rms), Variance, Outlet, Net Sales, AOV, Table Turnover, Avg Prep (KDS)

## /bi/custom-report-builder-library  `custom_report_builder_library`
- report-table | perm `reports.catalog.view` | api Reports | CHANGE
- Digest: Sections: Visual Custom Report Builder; Report Configuration — Restaurant Sales by Channel & Outlet; Step 8 · Live Report Preview; Saved Report Library | Columns: Outlet, Channel, Orders, Net Sales, AOV | Actions: Schedule Report, Save to Library

## /bi/data-quality-metric-governance  `data_quality_metric_governance`
- settings-form | perm `reports.operations.view` | api Reports | CHANGE
- Digest: Sections: Data Freshness, Metric Dictionary & Governance; Connected Domain Data Freshness; Official Metric Dictionary (Versioned) | Columns: Source Domain, Last Sync (IST), Pending Events, Reconciliation, Quality State, Metric, Formula & Exclusions, Source, Version

## /bi/financial-inventory-intelligence  `financial_inventory_intelligence`
- dashboard | perm `reports.operations.view` | api Reports | CHANGE
- Digest: Sections: Financial & Inventory Intelligence; Expense Budget vs Actual (Panel 08 GL); Expected vs Actual Stock Consumption (Panel 07) | Columns: Category, Budget, Actual, Variance, Ingredient, Recipe Expected, Physical Issued

## /bi/forecasting-business-insights  `forecasting_business_insights`
- dashboard | perm `reports.operations.view` | api Reports | DEFER
- Digest: Sections: Forecasting & Evidence-Based Insights; Verified Business Insights (With Supporting Evidence)
- Change: Forecasting model out of v1; show trailing averages only.

## /bi/hotel-performance  `hotel_performance_royal_grand_hotel_pms`
- dashboard | perm `reports.hotel.view` | api Reports | CHANGE
- Digest: Actions: Export report
- Change: Metrics come from report APIs; no client-side KPI math. [generic]

## /bi/hotel-performance-occupancy-analytics  `hotel_performance_occupancy_analytics`
- dashboard | perm `reports.hotel.view` | api Reports | CHANGE
- Digest: Sections: Hotel Performance & Occupancy Analytics; Room Category Performance; Booking Channel Mix & Ops Speed | Columns: Category, Occupancy, ADR, RevPAR, Net Room Rev
- Change: Metrics come from report APIs; no client-side KPI math. [generic]

## /bi/housekeeping-maintenance-analytics  `housekeeping_maintenance_analytics`
- dashboard | perm `maint.requests.view` | api Maintenance | CHANGE
- Digest: Sections: Property Housekeeping & Maintenance Benchmark | Columns: Property, Rooms Cleaned, Inspection Pass, Re-clean Rate, MTTR

## /bi/kitchen-performance-analytics  `kitchen_performance_analytics`
- dashboard | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Sections: Preparation Time by Station (Actual vs Benchmark) | Columns: Station, Items Prepared, Actual Avg Prep, SLA Target, Delayed Items, On-Time % | Actions: Today, 7 Days, 30 Days

## /bi/manager-bi-mobile  `manager_bi_mobile`
- mobile | perm `reports.operations.view` | api Reports | CHANGE
- Digest: Sections: Executive BI Pulse; Property Snapshot; Alerts & Scheduled Digests

## /bi/operational-housekeeping-maintenance-bi  `operational_housekeeping_maintenance_bi`
- list-detail | perm `maint.requests.view` | api Maintenance | CHANGE
- Digest: Sections: Operational, Housekeeping & Maintenance BI; Housekeeping & Engineering Performance by Hotel; Top Reactive Work Order Categories (MTD); Guest Request & Incident Resolution | Columns: Hotel Property, Avg Turnaround, 1st-Pass Inspect, PM vs Reactive, MTTR (Work Orders), Linen / Chem Cost / Occ Rm | Actions: Export Ops Brief

## /bi/qr-ordering-analytics  `qr_ordering_analytics`
- dashboard | perm `pos.qr.view` | api QR | CHANGE
- Digest: (static layout; see HTML)

## /bi/report-access-audit-analytics-settings  `report_access_audit_analytics_settings`
- dashboard | perm `audit.events.view` | api Audit | CHANGE
- Digest: Sections: Report Access Audit & Analytics Settings; Report Access & Export Audit Log; Fiscal Calendar & Analytical Defaults; External BI Connectors & Read Replicas | Columns: Timestamp (IST), User & Role, Action, Artifact / Report, Scope Applied, Outcome | Actions: Download Audit CSV, Save BI Settings

## /bi/restaurant-menu-kitchen-efficiency  `restaurant_menu_kitchen_efficiency`
- list-detail | perm `pos.menu.view` | api Menu | CHANGE
- Digest: Sections: Restaurant, Menu & Kitchen Efficiency; Menu Item Performance & Recipe Margin Reference | Columns: Menu Item, Qty Sold, Net Sales, Recipe Cost (Panel 07), Est. Contrib Margin

## /bi/restaurant-performance  `restaurant_performance`
- dashboard | perm `reports.restaurant.view` | api Reports | CHANGE
- Digest: Sections: Revenue by Order Channel; Top Selling Dishes | Columns: Item, Category, Qty Sold, Revenue, Margin | Actions: Today, 7 Days, 30 Days

## /bi/saved-dashboards-library  `saved_dashboards_library`
- board | perm `reports.catalog.view` | api Reports | CHANGE
- Digest: Sections: Saved Dashboards Library; Pinned & Certified Dashboards; All Saved Dashboards; MD Morning Revenue & Cash Pulse; Hotel Yield, ADR & Channel Mix; Outlet Kitchen SLA & Food Cost | Columns: Dashboard Name, Scope, Owner, Access Role, Last Refreshed, Actions | Actions: Clone, Share | Inputs: Search by name, owner, or tag...

## /bi/scheduled-reports-export-policy  `scheduled_reports_export_policy`
- display-board | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Sections: Scheduled Reports & Export Policy; Configured Report Schedules; Organisation Export & DLP Policy; Recent Manual & Scheduled Exports | Columns: Report / Digest, Cadence (IST), Channel & Format, Recipients, Last Run, Status | Actions: Run Test Digest, New Schedule

## /bi/workforce-customer-intelligence  `workforce_customer_intelligence`
- dashboard | perm `reports.operations.view` | api Reports | CHANGE
- Digest: Sections: Workforce & Customer Intelligence; Aggregated Department Workforce Metrics; Customer Retention by Segment (Panel 10) | Columns: Department, Headcount, Attendance, Overtime Hrs, Customer Cohort, Profiles, 90d Return, Avg. LTV (Rev)

## /org/integrations  `integrations_royal_hospitality_group`
- list-detail | perm `integrations.connections.view` | api Integrations | CHANGE
- Digest: Sections: Connected Integrations; Razorpay POS & UPI; MakeMyTrip & Booking; TallyPrime GST; WhatsApp Business; Zomato & Swiggy | Actions: Configure
- Change: Razorpay config + channel-manager adapter only; secrets never in UI after save. [generic]

## /platform/integrations  `integrations_super_admin`
- list-detail | perm `integrations.connections.view` | api Integrations | CHANGE
- Digest: Sections: Platform Integrations; Razorpay SaaS Billing; Amazon SES (ap-south-1); MSG91 Transactional | Actions: dark_mode light_mode, Configure, Test connection, Reconnect, View logs

## /platform/revenue-analytics  `revenue_analytics_super_admin`
- dashboard | perm `platform.tenants.view` | api Platform | CHANGE
- Digest: Sections: Revenue Analytics; Revenue by plan (MRR); Revenue by business module | Actions: dark_mode light_mode
