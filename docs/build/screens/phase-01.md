# Screens: Phase 01 Foundation

Source HTML: `frontend/stitch-export/stitch_hospitalityos_design_system/<folder>/code.html` (open only if the digest is not enough). Status: CHANGE = build from design with changes listed; BUILD = as designed; DEFER; MISSING = no design exists, create it.

Generic change for every CHANGE screen ("[generic]"): Remove hard-coded sample data and ₹ strings; render money from integer minor units; replace Tailwind CDN + remote images with the built design system (FRONTEND.md); add loading/empty/error/denied states.

## /app/403-404-500-maintenance-recovery  `403_404_500_maintenance_recovery`
- state-page | perm `maint.requests.view` | api Maintenance | CHANGE
- Digest: Sections: Universal System Error & Maintenance States; You don’t have permission to view this workspace; We couldn’t find that reservation or page; Something went wrong on our side; HospitalityOS is undergoing a planned upgrade; Inline Policy Block: Void Paid Folio / Override Rate | Actions: E1 · 403 Forbidden, E2 · 404 Not Found, E3 · 500 Server Error, E4 · Maintenance, E6 · Action Denied, Retry Request, Request Manager Approval

## /app/account-security  MISSING M09: Only owner_profile_security exists; every staff user needs MFA/session management.
- list-detail | perm `authenticated` | api - | MISSING

## /app/global-search-property-switcher-mobile  `global_search_property_switcher_mobile`
- mobile | perm `org.properties.view` | api Tenancy | CHANGE
- Digest: Sections: Search & Context | Actions: Global Search, Switch Property, Clear | Inputs: Filter assigned properties...

## /app/global-search-property-switcher-status  `global_search_property_switcher_status`
- list-detail | perm `org.properties.view` | api Tenancy | CHANGE
- Digest: Sections: Global Search, Property Switcher & System Status; C2 · Global Search (Role & Tenant Scoped); C4 · Property & Outlet Switcher | Actions: Clear | Inputs: Filter your assigned properties...

## /app/organisation-owner-first-time-onboarding  `organisation_owner_first_time_onboarding`
- auth-flow | perm `org.tenant.view` | api Tenancy | CHANGE
- Digest: Sections: First-Time Organisation Setup; Setup Checklist (B1–B9); B3 · Create Your First Property; B5 · Included Plan Modules; B9 · Ready for Operations | Actions: Previous Step, Save & Continue to Outlets

## /auth/invitation-acceptance-account-access-states  `invitation_acceptance_account_access_states`
- auth-flow | perm `authenticated` | api Auth | CHANGE
- Digest: Sections: Invitation Acceptance & Account Access States; You’ve been invited to Royal Hospitality Group; Invitation Edge States; A8 · Account & Workspace Access States; Too many failed sign-in attempts; Platform access temporarily paused; Your role assignment was removed | Actions: Decline Invitation

## /auth/mfa-setup-challenge-otp-verification  `mfa_setup_challenge_otp_verification`
- auth-flow | perm `authenticated` | api Auth | CHANGE
- Digest: Sections: Enter authenticator code; Set up authenticator app; Verify your contact | Actions: Request Admin MFA Reset, Confirm Enrollment, Change Email / Phone, Resend Code, Confirm Verification | Inputs: 000 000

## /auth/staff-authentication-mfa-mobile  `staff_authentication_mfa_mobile`
- auth-flow | perm `authenticated` | api Auth | CHANGE
- Digest: Sections: Sign in to your shift; Enter 6-digit code | Actions: Sign In, MFA / OTP, Shift Lock, Continue to Verification, pin Quick Switch with 4-Digit Shift PIN, Verify & Open Workspace, Use Backup Code
- Change: TOTP only (D-03). No SMS OTP for staff. [generic]

## /auth/workspace-login-forgot-reset-password  `workspace_login_forgot_reset_password`
- auth-flow | perm `authenticated` | api Auth | CHANGE
- Digest: Sections: Sign in to HospitalityOS; Request a password reset; Create a strong password | Actions: Show, Send Reset Instructions, Update Password & Sign In
- Change: Email + password then TOTP; generic errors; lockout messaging. [generic]

## /g/customer-sign-in-otp-verification  `customer_sign_in_otp_verification`
- auth-flow | perm `authenticated` | api Auth | CHANGE
- Digest: Sections: Sign in to Royal Hospitality | Actions: Resend OTP
- Change: Guest OTP by phone/email; 5 attempts, 10 min expiry; tenant resolved from public slug. [generic]

## /org/access-assignments  `access_assignments_royal_hospitality_group`
- list-detail | perm `iam.roles.view` | api Access | CHANGE
- Digest: Sections: Property & Outlet Access Assignments | Columns: Employee, Assigned Role, Property Scope, Outlet Scope, Workspaces, Action | Actions: + Assign scope, Edit scope

## /org/business-activity-audit  `business_activity_audit_royal_hospitality_group`
- report-table | perm `audit.events.view` | api Audit | CHANGE
- Digest: Sections: Organisation Activity & Audit Trail | Columns: Timestamp (IST), Actor, Event, Property Scope, IP Address | Actions: Export CSV

## /org/business-profile-branding  `business_profile_branding_royal_hospitality_group`
- detail | perm `org.tenant.view` | api Tenancy | CHANGE
- Digest: Sections: Business Profile & Branding; Legal & Tax Identity; Guest-Facing Branding | Actions: Save profile

## /org/business-settings  `business_settings_royal_hospitality_group`
- settings-form | perm `org.tenant.view` | api Tenancy | CHANGE
- Digest: Sections: Business Settings & Operational Rules; Regional & Financial Defaults; Hotel & Restaurant Operational Policies | Actions: Save configuration

## /org/departments  `departments_royal_hospitality_group`
- list-detail | perm `org.departments.view` | api Tenancy | CHANGE
- Digest: Sections: Departments; Create department | Columns: Department, Property / Scope, Department Head, Headcount, Cost Centre, Status, Action | Actions: + Create department, Configure, close, Cancel, Save department | Inputs: e.g. Banquet &amp; Events, CC-MR-BNQ

## /org/employees-team  `employees_team_royal_hospitality_group`
- list-detail | perm `iam.users.view` | api Access | CHANGE
- Digest: Sections: Employees & Team; Invite employee | Columns: Employee, ID, Role, Department, Assigned properties, Account status, Action | Actions: + Invite employee, Resend, Cancel, Send invitation | Inputs: e.g., Aarav Sharma, aarav@royalhospitality.in

## /org/notifications  `notifications_royal_hospitality_group`
- list-detail | perm `authenticated` | api Notifications | CHANGE
- Digest: Sections: Notifications & Escalations | Actions: Mark all read

## /org/organisation-detail  `organisation_detail_royal_hospitality_group`
- detail | perm `org.tenant.view` | api Tenancy | CHANGE
- Digest: Sections: Royal Hospitality Group; Organisation summary; Recent account activity; Subscription details; Feature entitlements; Immutable platform audit history | Columns: Property name, Property ID, Type, City, Outlets, Status, User, Email, Role | Actions: dark_mode light_mode, Manage subscription, Suspend, Overview, Properties (8), Subscriptions, Feature Entitlements

## /org/owner-profile-security  `owner_profile_security_royal_hospitality_group`
- detail | perm `authenticated` | api Auth | CHANGE
- Digest: Sections: Owner Profile & Account Security; Vikramaditya Singh; Authentication & Active Sessions | Actions: Save changes, Manage, Revoke

## /org/properties  `properties_royal_hospitality_group`
- list-detail | perm `org.properties.view` | api Tenancy | CHANGE
- Digest: Sections: Properties; Add Property Wizard (6-Step Flow) | Columns: Property name, Property ID, Category, City, Enabled modules, Outlets, Staff, Status, Actions | Actions: + Add property, Cancel, Create property | Inputs: e.g., Royal Courtyard Lucknow

## /org/restaurant-outlets  `restaurant_outlets_royal_hospitality_group`
- list-detail | perm `org.outlets.view` | api Tenancy | CHANGE
- Digest: Sections: Restaurant Outlets | Columns: Outlet name, Outlet ID, Parent property, Category, Hours (IST), KDS stations, Tables, Status | Actions: dark_mode light_mode

## /org/roles-permissions  `roles_permissions_royal_hospitality_group`
- list-detail | perm `iam.roles.view` | api Access | CHANGE
- Digest: Sections: Roles & Permissions (RBAC); Permission matrix — Property General Manager | Columns: Workspace / Resource, View, Create, Edit, Approve, Refund, Settings | Actions: + Create custom role, Property General Manager, Restaurant Manager, Front Desk Receptionist, Head Chef (Kitchen), Accountant (Shared), Organisation Owner Protected
