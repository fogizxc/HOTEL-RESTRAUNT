# Screens: Phase 11 HR & Workforce

Source HTML: `frontend/stitch-export/stitch_hospitalityos_design_system/<folder>/code.html` (open only if the digest is not enough). Status: CHANGE = build from design with changes listed; BUILD = as designed; DEFER; MISSING = no design exists, create it.

Generic change for every CHANGE screen ("[generic]"): Remove hard-coded sample data and ₹ strings; render money from integer minor units; replace Tailwind CDN + remote images with the built design system (FRONTEND.md); add loading/empty/error/denied states.

## /hr/attendance-time-clock-devices  `hr_04_attendance_time_clock_devices`
- list-detail | perm `hr.attendance.view` | api HR | CHANGE
- Digest: Sections: Attendance Register & Time-Clock Devices; Daily Attendance Register (23 Nov 2026); Connected Time-Clock & Biometric Terminals | Columns: Employee, Property · Shift, Check-In, Check-Out, Worked / OT, Status, Device ID & Model, Property & Location, Auth Mode | Actions: Sync All Devices

## /hr/employee-directory-org-chart  `hr_02_employee_directory_org_chart`
- list-detail | perm `hr.employees.view` | api HR | CHANGE
- Digest: Sections: Employee Master Directory & Hierarchy; Reporting Hierarchy (Royal Hospitality Group) | Columns: Employee, Designation & Dept, Primary Property, Employment Type, Reporting Manager, Status, Action

## /hr/employee-profile-onboarding  `hr_03_employee_profile_onboarding`
- wizard | perm `hr.employees.view` | api HR | CHANGE
- Digest: Sections: Aarav Sharma · EMP-0412; Onboarding Checklist (85% Complete); Compensation (Restricted HR/Payroll); Employee Lifecycle Timeline | Actions: Send RBAC Invite (Panel 02)

## /hr/employee-self-service-mobile  `hr_09_employee_self_service_mobile`
- mobile | perm `hr.payslips.view` | api Payroll | CHANGE
- Digest: Sections: Hi, Aarav Sharma; Latest Payslip (Oct 2026); Upcoming Shifts; My HR Requests | Actions: Start Break, Clock Out, View PDF

## /hr/hr-attendance-payroll-settings  `hr_15_hr_attendance_payroll_settings`
- settings-form | perm `hr.attendance.view` | api HR | CHANGE
- Digest: Sections: HR, Attendance & Payroll Settings; Attendance & Time-Clock Policies; Ecosystem Integrations; Payroll Sign-off & Dual-Control Approval Chain | Actions: Save Configuration

## /hr/leave-holiday-calendar  `hr_06_leave_holiday_calendar`
- calendar | perm `hr.leave.view` | api HR | CHANGE
- Digest: Sections: Leave Management & Holiday Calendar; Pending Leave Requests; Department Leave Balances (FY 2026–27); Property Holiday Calendar | Columns: Employee, Property & Dept, Leave Type, Dates (IST), Balance, Roster Impact, Action, Leave Policy, Annual Quota | Actions: + Record Leave, Decline, Approve

## /hr/manager-hr-approvals-mobile  `hr_10_manager_hr_approvals_mobile`
- mobile | perm `fin.journals.view` | api Accounting | CHANGE
- Digest: Sections: Manager & HR Approvals; Vikram Negi (Tandoor Chef); Suresh Yadav (Housekeeping); Ananya V. ↔ Priya N.; Ramesh Kumar (EMP-0197) | Actions: Decline, Approve, Reject, Verify & Save, Approve Swap

## /hr/offboarding-full-final-exit  `hr_12_offboarding_full_final_exit`
- board | perm `hr.employees.view` | api HR | CHANGE
- Digest: Sections: Offboarding, Clearance & Full & Final Exit; Active Offboarding Cases (3); Clearance Checklist — Nitin Rawat (EMP-0142); Full & Final Settlement Preview | Columns: Employee, Property & Dept, Exit Type, Last Working Day, Clearance, F&F Net | Actions: + Initiate Exit / Resignation
- Change: Uses employees.left_on/status; full-and-final settlement is a payroll run kind; add checklist table if needed. [generic]

## /hr/payroll-processing-posting  `hr_07_payroll_processing_posting`
- list-detail | perm `hr.payroll.view` | api Payroll | CHANGE
- Digest: Sections: Payroll Processing — Nov 2026 Cycle; Controlled 12-Step Payroll Run; Payroll Exceptions — Blocking Gate (3); Payroll Register Preview (318 Employees); Panel 08 Finance Journal Preview | Columns: Employee, Property, Exception Type, Computed Net, Resolution, Days, Gross, Deductions, Net Pay | Actions: Download Bank Advice, Lock & Post to Finance, Update Bank / Hold, Verify KYC, Cap Deduction

## /hr/people-workforce-overview  `hr_01_people_workforce_overview`
- dashboard | perm `hr.employees.view` | api HR | CHANGE
- Digest: Sections: People & Workforce Overview; Workforce by Property & Contract; Payroll Summary (Nov 2026); Workforce Alerts; Recent HR Lifecycle Activity | Columns: Time, Employee, Event, Property

## /hr/performance-relations  `hr_08_performance_relations`
- dashboard | perm `hr.performance.view` | api HR | CHANGE
- Digest: Sections: Performance, Training & Employee Relations; Q3 Performance & Probation Reviews; Mandatory Hospitality Certifications; Restricted Employee Relations & Disciplinary Log | Columns: Employee, Role & Property, Reviewer, Score, Status, Case ID, Subject, Category, Assigned Owner | Actions: + Start Appraisal Cycle

## /hr/recruitment-pipeline-job-openings  `hr_11_recruitment_pipeline_job_openings`
- list-detail | perm `hr.employees.view` | api HR | DEFER
- Digest: Sections: Recruitment Pipeline & Job Openings; Applied & Screened; Interview / Food Trial; Offer Sent; Accepted → Onboard; Active Job Requisitions | Columns: Req ID, Role & Department, Property, Salary Band, Applicants, Priority | Actions: + New Job Requisition
- Change: No recruitment tables in schema; defer or add job_openings/candidates in a later slice.

## /hr/salary-structure-statutory-config  `hr_13_salary_structure_statutory_config`
- settings-form | perm `hr.payroll.view` | api Payroll | CHANGE
- Digest: Sections: Salary Structure Builder & Statutory Config; Standard Hospitality CTC Templates; Indian Statutory Compliance Rules (FY 2026–27); Hospitality Allowances & Overtime Formulas | Columns: Template Name, Applicable Roles, Basic %, HRA %, Service Charge Pool, Assigned Staff | Actions: + New CTC Template

## /hr/shift-roster-coverage  `hr_05_shift_roster_coverage`
- calendar | perm `hr.shifts.view` | api HR | CHANGE
- Digest: Sections: Shift Roster & Coverage Planning | Columns: Employee / Dept, Mon 23 Nov, Tue 24 Nov, Wed 25 Nov, Thu 26 Nov, Fri 27 Nov | Actions: Publish Weekly Roster

## /hr/workforce-analytics-audit-history  `hr_14_workforce_analytics_audit_history`
- dashboard | perm `audit.events.view` | api Audit | CHANGE
- Digest: Sections: Workforce Analytics & Audit History; Property Labor Cost vs. Revenue (Nov 2026); Immutable HR & Payroll Audit Trail | Columns: Timestamp (IST), Actor, Action, Target Record, Source
- Change: Reads metric snapshots; no new tables. [generic]
