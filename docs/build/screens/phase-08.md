# Screens: Phase 08 Inventory & Procurement

Source HTML: `frontend/stitch-export/stitch_hospitalityos_design_system/<folder>/code.html` (open only if the digest is not enough). Status: CHANGE = build from design with changes listed; BUILD = as designed; DEFER; MISSING = no design exists, create it.

Generic change for every CHANGE screen ("[generic]"): Remove hard-coded sample data and ₹ strings; render money from integer minor units; replace Tailwind CDN + remote images with the built design system (FRONTEND.md); add loading/empty/error/denied states.

## /inventory/batch-lot-fefo-expiry-management  `batch_lot_fefo_expiry_management`
- list-detail | perm `inv.stock.view` | api Inventory | CHANGE
- Digest: Sections: Batch, Lot & FEFO Expiry Monitor | Columns: Batch / Lot #, Item & SKU, Location, Remaining Qty, Value, Expiry Date, FEFO Status, Action | Actions: Promote Chef Special

## /inventory/central-item-master-catalogue  `central_item_master_catalogue`
- list-detail | perm `inv.items.view` | api Inventory | CHANGE
- Digest: Sections: Central Item Master Catalogue | Columns: SKU / Barcode, Item Name & Category, Unit Hierarchy (Buy → Stock → Recipe), Group On-Hand, Reorder Level, Avg Cost, Tracking, Status | Actions: Import CSV, + Add Master Item, All Items (1,482), Food & Dairy (612), Beverages & Bar (284), Guest Amenities (196), Housekeeping & Chem (215) | Inputs: Search item, SKU, barcode...

## /inventory/goods-receiving-grn-inspection  `goods_receiving_grn_inspection`
- detail | perm `proc.orders.view` | api Procurement | CHANGE
- Digest: Sections: Goods Receiving Note (GRN-2026-0919); Line-Item Receiving, Batch & Expiry Capture | Columns: Item & SKU, PO Ordered, Accepted Qty, Damaged / Hold, Batch Number, Expiry Date, QC Status | Actions: Create Return Note, Post GRN to Stock Ledger

## /inventory/inventory-procurement-overview  `inventory_procurement_overview`
- dashboard | perm `proc.orders.view` | api Procurement | CHANGE
- Digest: Sections: Inventory & Procurement Overview; Procurement Pipeline; Consumption & Cost Control (MTD); Stock Distribution by Property & Hub; Critical Stock & Expiry Alerts; Recent Stock Movements (Immutable Ledger) | Columns: Location / Property, Active SKUs, Stock Value, In-Transit, Low Stock, Last Cycle Count, Timestamp (IST), Movement Type, Item & SKU

## /inventory/inventory-rules-approvals-storage  `inventory_rules_approvals_storage`
- settings-form | perm `fin.journals.view` | api Accounting | CHANGE
- Digest: Sections: Inventory Rules, Approval Thresholds & Storage; PO Approval Matrix (INR); Cross-Panel Ledger Automation; Storage Locations & Warehouse Bins | Columns: Location Code, Property & Store Name, Zone Type, Bins, Status | Actions: Save Policy Changes

## /inventory/item-creation-unit-conversion-wizard  `item_creation_unit_conversion_wizard`
- wizard | perm `inv.items.view` | api Inventory | CHANGE
- Digest: Sections: Create Master Stock Item; 3-Tier Unit Conversion Hierarchy; Tracking & Storage Policy; Property Reorder & Par Levels | Actions: Save & Publish SKU

## /inventory/laundry-housekeeping-supplies  `laundry_housekeeping_supplies`
- list-detail | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Sections: Active Laundry Batches (Hotel, Guest & Restaurant); Housekeeping Supplies (Synced with Panel 07 Inventory) | Columns: Batch ID, Type, Items, Vendor / Plant, Stage, Product, Stock Level, Reorder Threshold, Location | Actions: + Request Supplies (Panel 07)

## /inventory/purchase-orders-requisitions  `purchase_orders_requisitions`
- list-detail | perm `proc.orders.view` | api Procurement | CHANGE
- Digest: Sections: Purchase Orders & Requisitions | Columns: PO Number, Supplier, Deliver To, Line Items, Total (incl. GST), Expected Delivery, Status, Action | Actions: Convert Requisitions (9), + Create Purchase Order, All POs (16), Pending Approval (4), Issued / Open (7), Partially Received (3), Closed / Matched (2) | Inputs: Search PO#, supplier, property...

## /inventory/purchase-returns-debit-notes  `purchase_returns_debit_notes`
- list-detail | perm `proc.orders.view` | api Procurement | CHANGE
- Digest: Sections: Purchase Returns & Debit Notes | Columns: Return / Debit Note, Source GRN & Supplier, Returned Items, Reason, Debit Value, Status | Actions: + Issue Return Note

## /inventory/recipes-bom-food-costing  `recipes_bom_food_costing`
- list-detail | perm `inv.recipes.view` | api Recipes | CHANGE
- Digest: Sections: Recipe & BOM Management; Paneer Butter Masala; Ingredient Bill of Materials (1 Portion · 350g) | Columns: Ingredient / Sub-Recipe, Net Qty, Prep Waste %, Gross Deduct, Unit Rate, Line Cost | Actions: Version History, + New Recipe Version | Inputs: Search POS menu item or BOM...

## /inventory/rfqs-supplier-quote-comparison  `rfqs_supplier_quote_comparison`
- list-detail | perm `proc.orders.view` | api Procurement | DEFER
- Digest: Sections: RFQ-2026-0318 · Monthly Dry & Beverage Tender; Metro Cash & Carry; Reliance B2B Supply; NCR Wholesale Traders | Columns: Item & Qty, Metro Cash & Carry, Reliance B2B, NCR Wholesale | Actions: Award & Convert to PO, Selected for Award, Select Quote
- Change: RFQ comparison not in schema; v1 uses PO only.

## /inventory/smart-replenishment-par-planner  `smart_replenishment_par_planner`
- list-detail | perm `inv.stock.view` | api Inventory | CHANGE
- Digest: Sections: Smart Replenishment & Par-Level Planner; Recommended Reorders (24 Items Below Par) | Columns: Item & Property, Available, On Open PO, Par Target, Suggested Order, Preferred Supplier, Est. Cost | Actions: Generate 4 Draft POs
- Change: v1 = reorder_level based suggestions only; no forecasting model. [generic]

## /inventory/stock-ledger-multi-property-balances  `stock_ledger_multi_property_balances`
- report-table | perm `org.properties.view` | api Tenancy | CHANGE
- Digest: Sections: Stock By Location & Immutable Ledger; Multi-Location Stock Balances (Live FEFO); Immutable Stock Movement Ledger | Columns: Item / Batch, Location, On-Hand, Reserved, Available, In-Transit, Quarantined, Next Expiry, Ledger ID & Time

## /inventory/stock-transfers-physical-counts  `stock_transfers_physical_counts`
- list-detail | perm `inv.stock.view` | api Inventory | CHANGE
- Digest: Sections: Stock Transfers & Physical Cycle Counts; Inter-Property & Department Transfers; Physical Stock Count · Bar & Spirits (#CNT-2026-088) | Columns: Transfer ID, Source Location, Destination Location, Items Summary, Value, Status, Action, Item & SKU, System Expected | Actions: + Start Cycle Count, + New Stock Transfer, Confirm Receipt, Approve & Post Variances

## /inventory/stock-valuation-cogs-analytics  `stock_valuation_cogs_analytics`
- dashboard | perm `inv.stock.view` | api Inventory | CHANGE
- Digest: Sections: Stock Valuation & COGS Analytics; Valuation Breakdown by Category | Columns: Category, Opening (1 Nov), GRN Purchases, Consumption & Waste, Closing Value, Share %

## /inventory/suppliers-vendor-directory  `suppliers_vendor_directory`
- list-detail | perm `inv.suppliers.view` | api Inventory | CHANGE
- Digest: Sections: Approved Supplier & Vendor Directory | Columns: Supplier & GSTIN, Categories, Lead Time, On-Time SLA, QC Pass Rate, MTD Spend, Status | Actions: + Onboard Supplier

## /inventory/three-way-invoice-matching  `3_way_invoice_matching`
- report-table | perm `fin.ap.view` | api Accounting | CHANGE
- Digest: Sections: 3-Way Invoice Matching (PO ↔ GRN ↔ Invoice) | Columns: Vendor Invoice, PO & GRN, PO Amount, GRN Accepted, Billed Amount, Variance, Match Status | Actions: Release Matched Bills to Finance

## /inventory/warehouse-mobile-scanner  `warehouse_mobile_scanner`
- mobile | perm `inv.stock.view` | api Inventory | CHANGE
- Digest: Sections: Warehouse Scanner; Today's Queue (3); PO-1142 · FreshHarvest; TRF-2026-0415 → Noida; Dry Store Aisle 1–4 | Actions: qr_code_scanner, Continue GRN Scan, Dispatch In-Transit, Resume Count (19/38)

## /inventory/wastage-spoilage-shrinkage-log  `wastage_spoilage_shrinkage_log`
- list-detail | perm `inv.wastage.manage` | api Inventory | CHANGE
- Digest: Sections: Wastage, Spoilage & Shrinkage Log | Columns: Log ID & Time, Item & Location, Category, Qty Lost, Cost Impact, Approved By | Actions: + Log Wastage Entry
