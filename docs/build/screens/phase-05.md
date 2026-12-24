# Screens: Phase 05 Restaurant POS & QR

Source HTML: `frontend/stitch-export/stitch_hospitalityos_design_system/<folder>/code.html` (open only if the digest is not enough). Status: CHANGE = build from design with changes listed; BUILD = as designed; DEFER; MISSING = no design exists, create it.

Generic change for every CHANGE screen ("[generic]"): Remove hard-coded sample data and ₹ strings; render money from integer minor units; replace Tailwind CDN + remote images with the built design system (FRONTEND.md); add loading/empty/error/denied states.

## /app/offline-pos-draft-recovery-mobile  `offline_pos_draft_recovery_mobile`
- mobile | perm `authenticated` | api System | DEFER
- Digest: Sections: Table T-08 · Fine Dine; Local Sync Queue (3) | Actions: Retry Sync, Queue KOT Locally
- Change: ADR-011 online-only baseline: build only a connection-lost banner + in-memory draft; no offline mutation queue in v1.

## /app/offline-recovery-standard-empty-states  `offline_recovery_standard_empty_states`
- state-page | perm `authenticated` | api System | CHANGE
- Digest: Sections: Offline Recovery & Standard Empty States; E7 · Standard Empty State Patterns; No Purchase Orders Yet; No Matching Guests Found; Not Enough History for Forecast | Actions: Retry Sync Now
- Change: Keep generic empty/error states; drop offline-sync promises. [generic]

## /g/order/order-checkout-status-tracker  `order_checkout_status_tracker`
- board | perm `guest:qr` | api Public QR | CHANGE
- Digest: Sections: Estimated Delivery: 19:45 IST; Order Summary & Receipt; Payment Selection (Simulated) | Actions: Proceed to Hosted Pay · ₹1,055

## /g/order/qr-fallback-payment-retry-states  `qr_fallback_payment_retry_states`
- list-detail | perm `guest:qr` | api Public QR | CHANGE
- Digest: Sections: This table or room QR is no longer active; Royal Rooftop Lounge opens at 18:00 IST; No charge was captured for #ORD-8421 | Actions: Switch to Cash

## /g/order/restaurant-menu-cart-desktop  `restaurant_menu_cart_desktop`
- list-detail | perm `pos.menu.view` | api Menu | CHANGE
- Digest: Sections: Signature Menu; Subz Zafrani Dum Biryani; Charred Paneer Tikka; Your Order (2) | Actions: Add to Cart, Customise & Add | Inputs: Search dishes...

## /g/order/restaurant-menu-item-customisation  `restaurant_menu_item_customisation`
- list-detail | perm `pos.menu.view` | api Menu | CHANGE
- Digest: Sections: Signature Mains & Starters; Subz Zafrani Dum Biryani; Charred Paneer Tikka; Artisanal Mango Kulfi | Actions: Dine-in, Takeaway, Delivery, Regular (6 pcs) · ₹425, Platter (10 pcs) · ₹645, Add to Cart · ₹460, Sold Out | Inputs: Search biryani, kebabs, desserts...

## /g/order/room-qr-safe-room-service  `room_qr_safe_room_service`
- list-detail | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Sections: Royal Grand Hotel · Room 204; Privacy-Protected Room Session; Charge to Room Eligibility; Room-Service Menus; Need Towels, Housekeeping or Late Checkout?; Royal Spice — In-Room Dining | Actions: Verify Stay for Room Charge | Inputs: Registered Last Name (e.g. Sharma)
- Change: Room charge only after verifyRoomGuest; show verification step; no folio access from QR alone. [generic]

## /g/order/table-qr-shared-session-ordering  `table_qr_shared_session_ordering`
- list-detail | perm `guest:qr` | api Public QR | CHANGE
- Digest: Sections: Royal Fine Dine · Table 07; Your Orders at Table 07; Add More to Table 07; Charred Paneer Tikka | Actions: Call Waiter, Request Split / Help, Add

## /restaurant/billing-split-pay-refunds  `billing_split_pay_refunds_royal_fine_dine_pos`
- list-detail | perm `billing.refunds.view` | api Payments | CHANGE
- Digest: Sections: Split & Consolidated Billing; Collect Remaining Balance | Columns: Split / Payer, Method, Amount, Status, Action | Actions: Merge tables, Authorised refund, Equal Split 4 ways (₹1,710 ea), Item-based Split Assign per guest, Custom Amount Partial payments, Separate QR Bills By QR device, Confirm cash
- Change: Split/refund amounts validated server-side; refunds go through request/approve. [generic]

## /restaurant/customer-qr-menu-preview  `customer_qr_menu_preview_royal_fine_dine`
- list-detail | perm `pos.qr.view` | api QR | CHANGE
- Digest: Sections: Concurrent Multi-Customer QR Session Rules | Actions: + Add
- Change: Preview uses the real public menu endpoint. [generic]

## /restaurant/discounts-promotions  `discounts_promotions`
- list-detail | perm `pos.bills.discount` | api Bills | CHANGE
- Digest: Sections: Configured Discount Rules & Promo Codes | Columns: Rule / Code, Type, Value, Channel & Conditions, Approval, Redemptions, Status | Actions: + Create Promotion

## /restaurant/live-floor-plan  `live_floor_plan_royal_fine_dine_pos`
- board | perm `pos.sessions.view` | api Floor | CHANGE
- Digest: Sections: Restaurant Floor; Table T-01 | Actions: + Add table

## /restaurant/live-orders-kot-dispatch  `live_orders_kot_dispatch_royal_fine_dine_pos`
- board | perm `pos.orders.view` | api Orders | CHANGE
- Digest: Columns: Order & KOT, Channel & Table, Station, Elapsed, KDS Status, Amount, Action | Actions: Reprint KOT, Escalate KDS, Mark collected

## /restaurant/menu-management  `menu_management`
- list-detail | perm `pos.menu.view` | api Menu | CHANGE
- Digest: Columns: Item & SKU, Category, Diet, Tax Class, Price, Availability, Action | Actions: + Add menu item, Edit, Restore

## /restaurant/order-detail-kot  `order_detail_kot`
- detail | perm `pos.orders.view` | api Orders | CHANGE
- Digest: Sections: Order Items & KOT History; Order Timeline | Actions: Reprint KOT

## /restaurant/pos-ordering  `pos_ordering_royal_fine_dine_touchscreen`
- list-detail | perm `pos.orders.view` | api Orders | CHANGE
- Digest: Sections: Current Order Cart | Actions: All Items (64), Starters, Main Course, Indian Breads, Rice & Biryani, Beverages, Desserts | Inputs: Search dish name, SKU, or dietary tag...

## /restaurant/pos-settings  `pos_settings`
- settings-form | perm `pos.menu.view` | api Menu | CHANGE
- Digest: Sections: Taxes & Service Charge; QR Ordering & Kitchen Routing; Connected Printers & Terminals | Columns: Device, Station, IP / Port, Paper, Status | Actions: Save Changes, Test Print All

## /restaurant/qr-table-management  `qr_table_management_royal_fine_dine_pos`
- list-detail | perm `pos.qr.view` | api QR | CHANGE
- Digest: Sections: Unique Opaque QR Assignments; Branded Table Stand (A6) | Columns: Table, Opaque Token, Scans / Orders, Status, Actions | Actions: Print Studio (PDF/A4), Bulk generate QR, Generate, Regenerate, Download PNG / SVG / PDF

## /restaurant/reservations-waitlist  `reservations_waitlist`
- list-detail | perm `hotel.reservations.view` | api Reservations | CHANGE
- Digest: Sections: Live Walk-in Waitlist; Tonight's Table Reservations | Columns: Time, Guest, Party, Table, Notes, Status, Action | Actions: + Add Walk-in, + New Reservation, Notify SMS, Call Guest
- Change: Waitlist has no table: add waitlist_entries (phase 05 SCHEMA_ADDITIONS) or drop the waitlist tab in v1. [generic]

## /restaurant/restaurant-overview  `restaurant_overview_royal_fine_dine_pos`
- dashboard | perm `reports.restaurant.view` | api Reports | CHANGE
- Digest: Sections: Restaurant Overview; Table status summary; Orders by channel; Best-selling menu items; Operational alerts | Columns: Item, Qty, Revenue, Status

## /restaurant/room-service-qr  `room_service_qr_royal_grand_hotel_pms`
- list-detail | perm `pos.qr.view` | api QR | CHANGE
- Digest: Sections: Room Service & QR Ordering Integration; Active Room Service Orders | Columns: Order ID, Room & Guest, Outlet, Kitchen Status, Payment & Folio, Amount

## /restaurant/table-management  `table_management`
- list-detail | perm `pos.sessions.view` | api Floor | CHANGE
- Digest: Columns: Table, Floor & Area, Seats, QR Status, Session, Waiter, Status, Action | Actions: + Create table

## /restaurant/table-service-requests  `table_service_requests`
- list-detail | perm `hotel.service_requests.view` | api Service | CHANGE
- Digest: Sections: Live Service Queue | Columns: Table, Request Type, Guest Note, Assigned Waiter, Elapsed, Priority, Action | Actions: Acknowledge All, Mark Resolved

## /restaurant/table-sessions  `table_sessions_royal_fine_dine_pos`
- list-detail | perm `pos.sessions.view` | api Floor | CHANGE
- Digest: Sections: Concurrent Orders in Session #SES-8812 | Columns: Order ID, Channel / Seat, Items, KOT Status, Amount, Billing Mode

## /restaurant/takeaway-delivery  `takeaway_delivery`
- list-detail | perm `pos.orders.view` | api Orders | CHANGE
- Digest: Sections: Takeaway Pickup Queue; Delivery Dispatch Queue | Actions: Assign rider
- Change: Delivery-partner integrations are out of v1; build takeaway only, mark delivery tab disabled. [generic]

## /restaurant/tips  MISSING M06: Tip pooling/payout view; no page today.
- list-detail | perm `pos.bills.tip` | api - | MISSING

## /restaurant/variants-add-ons-combos  `variants_add_ons_combos`
- list-detail | perm `pos.menu.view` | api Menu | CHANGE
- Digest: Sections: Variants & Add-on Groups; Active Combos & Meal Schedules
