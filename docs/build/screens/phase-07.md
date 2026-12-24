# Screens: Phase 07 Housekeeping & Maintenance

Source HTML: `frontend/stitch-export/stitch_hospitalityos_design_system/<folder>/code.html` (open only if the digest is not enough). Status: CHANGE = build from design with changes listed; BUILD = as designed; DEFER; MISSING = no design exists, create it.

Generic change for every CHANGE screen ("[generic]"): Remove hard-coded sample data and ₹ strings; render money from integer minor units; replace Tailwind CDN + remote images with the built design system (FRONTEND.md); add loading/empty/error/denied states.

## /hk/cleaning-schedules-checklists  `cleaning_schedules_checklists`
- list-detail | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Sections: Recurring Cleaning Schedules; Checklist Templates (Versioned) | Columns: Schedule, Frequency, Window, Status | Actions: + New Schedule, + New Template

## /hk/cleaning-task-directory-assignment  `cleaning_task_directory_assignment`
- list-detail | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Columns: Task ID, Room / Area, Task Type, Priority, Assigned To, Due, Status | Actions: Bulk Assign (Rooms 101–108), + New Cleaning Task

## /hk/department-settings-sla  `department_settings_sla`
- settings-form | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Sections: Housekeeping & Room Release Policies; Maintenance, Linen & Lost-and-Found Policies | Actions: Save Policies

## /hk/linen-guest-service-requests  `linen_guest_service_requests`
- list-detail | perm `hotel.service_requests.view` | api Service | CHANGE
- Digest: Sections: Hotel Linen & Laundry Tracking | Columns: Req ID, Room, Source, Request, Assigned, Status, Linen Category, Clean / Available, In Rooms | Actions: + Create Laundry Batch

## /hk/live-room-status  `live_room_status_pms_synced`
- board | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Columns: Room, Category, Occupancy (PMS), Housekeeping, Inspection, Maintenance, Assigned Staff, Action

## /hk/lost-found-registry  `lost_found_registry`
- list-detail | perm `hk.lost_found.view` | api Housekeeping | CHANGE
- Digest: Columns: Item ID, Description, Found Location, Found By, Custody Vault, Status, Action | Actions: + Register Found Item, Verify Claim

## /hk/maintenance-inspection-history  `maintenance_inspection_history`
- report-table | perm `maint.requests.view` | api Maintenance | CHANGE
- Digest: Columns: Inspection / WO, Asset / Location, Type, Inspector, Parts + Labour, Outcome | Actions: Verify Selected Repair

## /hk/maintenance-operations-requests  `maintenance_operations_requests`
- list-detail | perm `maint.requests.view` | api Maintenance | CHANGE
- Digest: Columns: Req ID, Location, Category, Source, Priority, Status | Actions: + Report Maintenance Issue

## /hk/maintenance-work-orders  `maintenance_work_orders`
- list-detail | perm `maint.requests.view` | api Maintenance | CHANGE
- Digest: Columns: WO ID, Location / Asset, Category, Issue, Technician, Est. Cost, Status | Actions: + Create Work Order

## /hk/preventive-maintenance-assets  `preventive_maintenance_assets`
- list-detail | perm `maint.requests.view` | api Maintenance | CHANGE
- Digest: Sections: Preventive Maintenance Schedules; Property Asset Registry (Non-Financial) | Columns: Asset, Category, Frequency, Next Due, Team, Status, Asset ID, Name, Location | Actions: + Register Property Asset

## /hk/property-incident-reports  `property_incident_reports`
- report-table | perm `org.properties.view` | api Tenancy | CHANGE
- Digest: Columns: Incident ID, Category, Location, Severity, Assigned Manager, Status | Actions: + Log Incident
- Change: No incident table: add incident_reports (phase 07 SCHEMA_ADDITIONS). [generic]

## /hk/property-operations-housekeeping-maintenance  `property_operations_housekeeping_maintenance`
- list-detail | perm `org.properties.view` | api Tenancy | CHANGE
- Digest: Sections: Property Operations; Housekeeping Task Performance; Maintenance Summary; Property Readiness Comparison (Royal Hospitality Group); Operational Alerts | Columns: Property, Areas / Rooms, Ready, Awaiting Clean, Maint. Blocked, Open WOs, Status

## /hk/public-area-cleaning  `public_area_cleaning`
- list-detail | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Columns: Area, Property, Schedule, Last Cleaned, Assigned Team, Status | Actions: + Quick Cleaning Request

## /hk/room-cleaning-board  `room_cleaning_board`
- board | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Sections: Room Cleaning Board; Unassigned (2); Assigned (1); Cleaning (1); Awaiting Inspection (1); Approved / Ready (1) | Actions: + Bulk Assign Floor, Assign Staff

## /hk/room-quality-inspection  `room_quality_inspection`
- detail | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Sections: Room 206 · Executive Suite; Inspection Queue | Actions: Fail & Re-clean, Pass Inspection

## /hk/room-readiness-pms-release  `room_readiness_pms_release`
- list-detail | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Sections: 3-Dimension Operational Readiness Matrix | Columns: Room, Housekeeping Readiness, Maintenance Readiness, PMS Availability, Blocking Reason, Release

## /hk/staff-mobile-housekeeping  `staff_mobile_housekeeping`
- mobile | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Sections: Sunita Devi; Room 209 · VIP Prep | Actions: Complete Mandatory Items First, Report Maintenance, Request Supplies, Accept

## /hk/team-shift-handover  `team_shift_handover`
- list-detail | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Sections: Active Housekeeping & Maintenance Staff (Evening Shift); Shift Handover Summary (Evening → Night Shift) | Columns: Employee, Department / Skill, Assigned Zone, Assigned, Completed, Status | Actions: Confirm Shift Handover

## /hk/technician-mobile-workspace  `technician_mobile_workspace`
- mobile | perm `maint.requests.view` | api Maintenance | CHANGE
- Digest: Sections: Ramesh Sharma; Room 205 · Split AC | Actions: Complete & Request Inspection, Request Parts, Upload Photo
