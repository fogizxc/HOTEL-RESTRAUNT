# Screens: Phase 04 Hotel PMS & Guest Booking

Source HTML: `frontend/stitch-export/stitch_hospitalityos_design_system/<folder>/code.html` (open only if the digest is not enough). Status: CHANGE = build from design with changes listed; BUILD = as designed; DEFER; MISSING = no design exists, create it.

Generic change for every CHANGE screen ("[generic]"): Remove hard-coded sample data and ₹ strings; render money from integer minor units; replace Tailwind CDN + remote images with the built design system (FRONTEND.md); add loading/empty/error/denied states.

## /g/stay/booking-review-simulated-checkout  `booking_review_simulated_checkout`
- wizard | perm `public` | api Public Booking | CHANGE
- Digest: Sections: Deluxe King · Flexible Bed & Breakfast; Primary Guest Details; Payment Method (Simulated Hosted Checkout)
- Change: Replace simulated checkout with real Razorpay Checkout via createPaymentIntent; never mark paid from the browser. [generic]

## /g/stay/hotel-search-booking-desktop  `hotel_search_booking_desktop`
- list-detail | perm `public` | api Public Booking | CHANGE
- Digest: Sections: Deluxe King Room; Royal Heritage Suite; Your Stay Summary | Actions: Check Rooms, Unavailable

## /g/stay/hotel-search-room-selection  `hotel_search_room_selection`
- list-detail | perm `hk.tasks.view` | api Housekeeping | CHANGE
- Digest: Sections: Available Rooms & Rate Plans; Deluxe King Room; Royal Heritage Suite | Actions: Update Search, Unavailable

## /g/stay/manage-booking  MISSING M08: Guests cannot view or cancel a booking.
- list-detail | perm `guest:otp` | api - | MISSING

## /g/stay/portal-discovery-desktop  `portal_discovery_desktop`
- list-detail | perm `public` | api Public Booking | CHANGE
- Digest: Sections: Stays and dining, crafted around your visit.; Our Hotels & Signature Restaurants; Royal Grand Hotel · Meerut; Royal Business Hotel · Delhi; Royal Fine Dine · Noida

## /g/stay/portal-home-property-discovery  `portal_home_property_discovery`
- list-detail | perm `org.properties.view` | api Tenancy | CHANGE
- Digest: Sections: Stays and dining, crafted around your visit.; At the Property?; Explore Our Destinations; Royal Grand Hotel · Meerut; Royal Fine Dine · Noida

## /g/stay/property-outlet-detail  `property_outlet_detail`
- detail | perm `org.properties.view` | api Tenancy | CHANGE
- Digest: Sections: Royal Grand Hotel, Meerut; On-Property Dining Outlets; Property Policies; Royal Spice · All-Day Dining; Royal Rooftop Lounge

## /hotel/arrivals-departures  `arrivals_departures_royal_grand_hotel_pms`
- list-detail | perm `hotel.stays.view` | api Stays | CHANGE
- Digest: Sections: 6-Step Check-in Wizard; Checkout & Settlement | Actions: Complete Check-in (Room 301), Express checkout

## /hotel/front-desk  `front_desk_royal_grand_hotel_pms`
- list-detail | perm `hotel.reservations.view` | api Reservations | CHANGE
- Digest: Sections: Front Desk Command Centre; Active Front Desk Queue | Columns: Queue Type, Guest, Room, Readiness, Balance, Fast Action

## /hotel/group-reservations  `group_reservations_royal_grand_hotel_pms`
- list-detail | perm `hotel.groups.view` | api Groups | CHANGE
- Digest: Sections: Group & Wedding Room Blocks | Columns: Group Name & Ref, Type, Dates, Rooms (Assigned), Total Value, Balance | Actions: + Create group block

## /hotel/guest-directory  `guest_directory_royal_grand_hotel_pms`
- list-detail | perm `crm.customers.view` | api Customers | CHANGE
- Digest: Columns: Guest & ID, Contact, Country, Stays, Last Visit, Lifetime Spend, Tier, Action | Actions: + New guest | Inputs: Search name, phone, email...

## /hotel/guest-documents  `guest_documents_royal_grand_hotel_pms`
- list-detail | perm `hotel.guest_documents.view` | api Customers | CHANGE
- Digest: Columns: Guest, Document Type, Masked ID, Verified By, Retention Policy, Status, Action | Actions: Inspect, Upload

## /hotel/guest-folios  `guest_folios_royal_grand_hotel_pms`
- list-detail | perm `hotel.folios.view` | api Folios | CHANGE
- Digest: Sections: Folio Ledger (Auditable) | Columns: Date (IST), Description, Source Dept, Reference, Debit, Credit, Balance | Actions: Split folio, + Post charge, Collect ₹14,250

## /hotel/guest-profile  `guest_profile_royal_grand_hotel_pms`
- detail | perm `crm.customers.view` | api Customers | CHANGE
- Digest: Sections: Dr. Arvind Goyal; Stay & Room Preferences; Recent Stay History

## /hotel/hotel-overview  `hotel_overview_royal_grand_hotel_pms`
- dashboard | perm `hotel.reservations.view` | api Reservations | CHANGE
- Digest: Sections: Hotel Overview; Room revenue performance; Front desk operations; Today's Arrivals; Today's Departures; Operational alerts | Columns: Guest, Room, ETA, Deposit, Status, Balance | Inputs: Search guest, RES#, room...

## /hotel/hotel-settings-policies-taxes  `hotel_settings_policies_taxes_royal_grand_hotel_pms`
- settings-form | perm `hotel.rate_plans.view` | api Hotel Setup | CHANGE
- Digest: Sections: Property & Check-in/out Policies; Configurable Tax & Operational Preferences | Actions: Save settings

## /hotel/in-house-guests  `in_house_guests_royal_grand_hotel_pms`
- list-detail | perm `hotel.stays.view` | api Stays | CHANGE
- Digest: Columns: Room, Guest, Stay Dates, Occupants, Folio Balance, Requests, Actions | Inputs: Filter in-house guest or room...

## /hotel/inventory-control  MISSING M07: Per-date total/overbook_limit; overbooking OFF by default.
- list-detail | perm `hotel.inventory.manage` | api - | MISSING

## /hotel/new-reservation-wizard  `new_reservation_wizard_royal_grand_hotel_pms`
- wizard | perm `hotel.reservations.view` | api Reservations | CHANGE
- Digest: Sections: Step 1 — Stay Details; Step 2 & 3 — Available Categories & Room Assignment; Step 4 — Guest Information; Pricing & Deposit Summary | Actions: Selected (Room 202), Select, Confirm reservation, Save as tentative | Inputs: Search existing or enter name

## /hotel/night-audit  `night_audit_royal_grand_hotel_pms`
- report-table | perm `audit.events.view` | api Audit | CHANGE
- Digest: Sections: Night Audit Checklist | Actions: Close business date

## /hotel/rates-availability  `rates_availability_royal_grand_hotel_pms`
- list-detail | perm `hotel.rate_plans.view` | api Hotel Setup | CHANGE
- Digest: Sections: Active Rate Plans & Restrictions | Columns: Rate Plan, Category, Inclusions, Cancellation, Min / Max Stay, Weekday, Weekend | Actions: + Create rate plan

## /hotel/reservation-calendar  `reservation_calendar_royal_grand_hotel_pms`
- calendar | perm `hotel.reservations.view` | api Reservations | CHANGE
- Digest: Sections: Reservation Calendar | Columns: Room, 22 Nov, 23 Nov (Today), 24 Nov, 25 Nov, 26 Nov, 27 Nov, 28 Nov | Actions: Timeline, Room-type, Weekly

## /hotel/reservation-detail  `reservation_detail_royal_grand_hotel_pms`
- detail | perm `hotel.reservations.view` | api Reservations | CHANGE
- Digest: Sections: Rajeshwari Devi; Reservation Timeline & Audit; Stay & Payment Summary | Actions: Modify

## /hotel/reservation-directory  `reservation_directory_royal_grand_hotel_pms`
- list-detail | perm `hotel.reservations.view` | api Reservations | CHANGE
- Digest: Sections: Reservations | Columns: Res ID, Guest & Contact, Dates (Nights), Room, Source, Amount, Payment, Status, Action | Inputs: Guest, #RES, or room...

## /hotel/room-inventory-overview  `room_inventory_overview_royal_grand_hotel_pms`
- dashboard | perm `hotel.rate_plans.view` | api Hotel Setup | CHANGE
- Digest: Sections: Room Status & Physical Inventory | Actions: + Add room

## /hotel/room-transfers  `room_transfers_royal_grand_hotel_pms`
- list-detail | perm `hotel.stays.view` | api Stays | CHANGE
- Digest: Sections: Initiate Room Move; Recent Room Transfer History | Actions: Confirm Room Transfer (101 → 205)

## /hotel/room-types-amenities  `room_types_amenities_royal_grand_hotel_pms`
- list-detail | perm `hotel.rate_plans.view` | api Hotel Setup | CHANGE
- Digest: Columns: Category, Max Occupancy, Bed Config, Key Amenities, Rooms, Base Rate, Action | Actions: + Add category, Edit

## /hotel/service-requests  `service_requests_royal_grand_hotel_pms`
- list-detail | perm `hotel.service_requests.view` | api Service | CHANGE
- Digest: Columns: Req ID, Room & Guest, Category, Source, Assigned To, Status | Actions: + Log request

## /hotel/walk-in-booking  `walk_in_booking_royal_grand_hotel_pms`
- list-detail | perm `hotel.reservations.view` | api Reservations | CHANGE
- Digest: Sections: Guest & Immediate Room Assignment; Walk-in Settlement | Actions: 202 Deluxe · ₹7,500, 205 Deluxe · ₹7,500, 304 Exec · ₹9,800, 401 Jr Suite · ₹14,500, Assign Room 202 & Check In
