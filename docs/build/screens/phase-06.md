# Screens: Phase 06 Kitchen Display

Source HTML: `frontend/stitch-export/stitch_hospitalityos_design_system/<folder>/code.html` (open only if the digest is not enough). Status: CHANGE = build from design with changes listed; BUILD = as designed; DEFER; MISSING = no design exists, create it.

Generic change for every CHANGE screen ("[generic]"): Remove hard-coded sample data and ₹ strings; render money from integer minor units; replace Tailwind CDN + remote images with the built design system (FRONTEND.md); add loading/empty/error/denied states.

## /kitchen/all-kitchen-stations  `all_kitchen_stations`
- list-detail | perm `kitchen.routing.view` | api Kitchen | CHANGE
- Digest: Sections: Main Kitchen (Curries & Rice); Tandoor & Grill Station; Beverage & Mocktail Bar; Dessert & Pastry Station; Bakery & Cold Prep | Actions: + Add Kitchen Station, Pause Intake, Resume Station

## /kitchen/cancelled-recalled-tickets  `cancelled_recalled_tickets`
- list-detail | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Columns: KOT / Order, Event, Item(s), Reason, Authorised By, Time, Action | Actions: Reissue KOT

## /kitchen/course-management  `course_management`
- list-detail | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Sections: #ORD-9041 · Table T-07; #ORD-9045 · Table T-09 | Actions: Fire Scheduled Courses Due Now, Fire Next Course, Release Now, Hold Course 2, Fire Course

## /kitchen/delayed-orders-escalations  `delayed_orders_escalations`
- list-detail | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Columns: KOT / Order, Station, Delayed Item, Target, Elapsed, Delay, Delay Reason, Action | Actions: Notify Restaurant Manager, Escalate Expo, Reassign Cook

## /kitchen/display-device-configuration  `display_device_configuration`
- settings-form | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Columns: Device ID, Station, Resolution, Theme & Text, Audio Alerts, Status (Demo) | Actions: + Register Display

## /kitchen/item-preparation-queue  `item_preparation_queue`
- board | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Columns: Item & Modifiers, Qty, Parent KOT, Table / Ref, Station, Elapsed, Priority, Status, Action | Actions: Batch Accept Selected, Mark Ready, Accept

## /kitchen/item-unavailability-exceptions  `item_unavailability_exceptions`
- list-detail | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Columns: Menu Item, Station, Reason, Requested By, POS Sync, Action | Actions: + Mark Item Unavailable, Restore, Notify POS

## /kitchen/kds-operational-settings  `kds_operational_settings`
- display-board | perm `authenticated` | api System | CHANGE
- Digest: Sections: Ticket, Course & Completion Policies; Handoff, Approvals & Display Defaults | Actions: Save KDS Policies

## /kitchen/kitchen-alerts-notifications  `kitchen_alerts_notifications`
- list-detail | perm `authenticated` | api Notifications | CHANGE
- Digest: Sections: Severe Peanut & Cashew Allergy on #KOT-4185 (Table T-04); Display KDS-BAK-05 (Bakery & Cold Prep) Offline; #KOT-4180 Exceeded 14m Target (+6m 10s) | Actions: Acknowledge, Escalate IT

## /kitchen/kitchen-expo-pass-dark  `kitchen_expo_pass_dark`
- display-board | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Sections: Kitchen Expo & Pass; #ORD-9041 · Table T-07; #ORD-9038 · Room #408 | Actions: Ping Main Kitchen, Mark Order Ready, Mark Order Ready & Notify Room Service

## /kitchen/kitchen-overview-kds  `kitchen_overview_kds`
- display-board | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Sections: Kitchen Overview; Station Performance; Operational Alerts; Live KOT Feed (from Restaurant POS); Kitchen Activity Timeline | Columns: Station, Tickets, Pending, Preparing, Ready, Delayed, Avg Prep, Status, KOT

## /kitchen/kitchen-shift-management  `kitchen_shift_management`
- list-detail | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Sections: Dinner Service Shift · 17:00–23:30 IST; Shift Handover Checklist (Preserves All Unfinished KOTs) | Actions: Confirm Shift Handover

## /kitchen/kitchen-station-management  `kitchen_station_management`
- list-detail | perm `kitchen.routing.view` | api Kitchen | CHANGE
- Digest: Columns: Code, Station Name, Supported Categories, Assigned Display, Hours, Status | Actions: + Create Station

## /kitchen/kitchen-team-assignments  `kitchen_team_assignments`
- list-detail | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Columns: Employee, ID, Kitchen Role, Assigned Station, Shift, Workload, Status | Actions: + Assign Staff to Station

## /kitchen/kot-detail-inspection  `kot_detail_inspection`
- detail | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Sections: #KOT-4182 · Table T-07; Ordered Items & Station Routing; Audit & Preparation History | Columns: Item, Qty, Modifiers & Notes, Station, Elapsed, Status | Actions: Reprint KOT (Audit Logged)

## /kitchen/kot-routing-configuration  `kot_routing_configuration`
- settings-form | perm `kitchen.routing.view` | api Kitchen | CHANGE
- Digest: Sections: Active Multi-Station Routing Rules | Columns: Priority, Method, Match Criteria, Target Station, Fallback Station, Status | Actions: Test Routing Rule, + Create Routing Rule, Assign Fallback

## /kitchen/live-kitchen-board-dark-operational  `live_kitchen_board_dark_operational`
- display-board | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Sections: Live Kitchen Board; New (2); Accepted (1); Preparing (2); Ready (1); Completed (1) | Actions: Accept KOT, Start Preparation, Mark Item Ready, Mark Ready

## /kitchen/my-station-tandoor-grill-dark  `my_station_tandoor_grill_dark`
- mobile | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Sections: My Station: Tandoor & Grill; 4× Butter Naan; 2× Tandoori Lamb Chops; 3× Garlic Naan | Actions: Report Unavailable Ingredient, Accept Item, Request Assistance, Mark Ready, Pause w/ Reason

## /kitchen/preparation-time-sla-settings  `preparation_time_sla_settings`
- settings-form | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Sections: Target Preparation & Escalation Rules | Columns: Course / Category, Station, Target Time, Warning, Critical, Escalation | Actions: Save SLA Thresholds

## /kitchen/ready-for-pickup-handoff  `ready_for_pickup_handoff`
- list-detail | perm `kitchen.tickets.view` | api Kitchen | CHANGE
- Digest: Sections: Orders Awaiting Collection (4) | Columns: KOT / Order, Destination, Channel, Items Ready, Waiting, Assigned Staff, Handoff Action | Actions: Ping All Assigned Waiters, Mark Handed Over, Mark Collected, Notify Customer
