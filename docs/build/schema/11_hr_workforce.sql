-- PHASE 11 HR: employees, shifts (no overlap), attendance punches, leave, payroll (maker-checker, payslips immutable).
\set ON_ERROR_STOP on
CREATE TABLE designations (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), name text NOT NULL, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, name));
CREATE TABLE employees (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), user_id uuid REFERENCES users(id), employee_code text NOT NULL, full_name text NOT NULL, property_id uuid, department_id uuid, designation_id uuid, joined_on date NOT NULL, left_on date,
  phone text, bank_account_ciphertext bytea, pan_ciphertext bytea, status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','on_leave','exited')), version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, employee_code), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id), FOREIGN KEY (tenant_id, department_id) REFERENCES departments (tenant_id, id), FOREIGN KEY (tenant_id, designation_id) REFERENCES designations (tenant_id, id)
);
CREATE TABLE shift_templates (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), name text NOT NULL, start_time time NOT NULL, end_time time NOT NULL, PRIMARY KEY (tenant_id, id));
CREATE TABLE employee_shifts (
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), employee_id uuid NOT NULL, property_id uuid NOT NULL, during tstzrange NOT NULL CHECK (NOT isempty(during)), status text NOT NULL DEFAULT 'scheduled' CHECK (status IN ('scheduled','swapped','cancelled')),
  PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, employee_id) REFERENCES employees (tenant_id, id), FOREIGN KEY (tenant_id, property_id) REFERENCES properties (tenant_id, id),
  CONSTRAINT no_overlapping_shifts EXCLUDE USING gist (tenant_id WITH =, employee_id WITH =, during WITH &&) WHERE (status <> 'cancelled')
);
CREATE TABLE attendance_records (  -- raw punch events only; no biometric templates
  tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), employee_id uuid NOT NULL, property_id uuid NOT NULL, event_type text NOT NULL CHECK (event_type IN ('clock_in','clock_out','break_start','break_end')), at timestamptz NOT NULL,
  source text NOT NULL CHECK (source IN ('device','mobile','manual')), device_ref text, idempotency_key text NOT NULL, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, idempotency_key), FOREIGN KEY (tenant_id, employee_id) REFERENCES employees (tenant_id, id)
);
CREATE TABLE leave_policies (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), name text NOT NULL, annual_days numeric(5,1) NOT NULL CHECK (annual_days >= 0), PRIMARY KEY (tenant_id, id));
CREATE TABLE leave_balances (tenant_id uuid NOT NULL, employee_id uuid NOT NULL, policy_id uuid NOT NULL, year int NOT NULL, balance_days numeric(5,1) NOT NULL, PRIMARY KEY (tenant_id, employee_id, policy_id, year), CONSTRAINT no_negative_leave CHECK (balance_days >= 0),
  FOREIGN KEY (tenant_id, employee_id) REFERENCES employees (tenant_id, id), FOREIGN KEY (tenant_id, policy_id) REFERENCES leave_policies (tenant_id, id));
CREATE TABLE leave_requests (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), employee_id uuid NOT NULL, policy_id uuid NOT NULL, from_date date NOT NULL, to_date date NOT NULL, days numeric(5,1) NOT NULL CHECK (days > 0),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved','rejected','cancelled')), approved_by uuid, version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id), CHECK (to_date >= from_date),
  FOREIGN KEY (tenant_id, employee_id) REFERENCES employees (tenant_id, id), FOREIGN KEY (tenant_id, policy_id) REFERENCES leave_policies (tenant_id, id));
CREATE TABLE pay_components (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), code text NOT NULL, name text NOT NULL, kind text NOT NULL CHECK (kind IN ('earning','deduction','employer_contribution')), PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, code));
CREATE TABLE salary_structures (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), employee_id uuid NOT NULL, effective_from date NOT NULL, components jsonb NOT NULL, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, employee_id, effective_from),
  FOREIGN KEY (tenant_id, employee_id) REFERENCES employees (tenant_id, id));
CREATE TABLE payroll_runs (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), legal_entity_id uuid NOT NULL, period_month date NOT NULL CHECK (period_month = date_trunc('month', period_month)::date),
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','calculated','approved','paid')), prepared_by uuid NOT NULL, approved_by uuid, approved_at timestamptz, version int NOT NULL DEFAULT 1, updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, legal_entity_id, period_month), CHECK (approved_by IS NULL OR approved_by <> prepared_by), CHECK (status NOT IN ('approved','paid') OR approved_by IS NOT NULL), FOREIGN KEY (tenant_id, legal_entity_id) REFERENCES legal_entities (tenant_id, id));
CREATE TABLE payroll_lines (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), run_id uuid NOT NULL, employee_id uuid NOT NULL, gross_minor bigint NOT NULL CHECK (gross_minor >= 0), deductions_minor bigint NOT NULL CHECK (deductions_minor >= 0), net_minor bigint NOT NULL,
  breakdown jsonb NOT NULL, PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, run_id, employee_id), CHECK (net_minor = gross_minor - deductions_minor), FOREIGN KEY (tenant_id, run_id) REFERENCES payroll_runs (tenant_id, id), FOREIGN KEY (tenant_id, employee_id) REFERENCES employees (tenant_id, id));
CREATE TABLE payslips (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), payroll_line_id uuid NOT NULL, file_id uuid, issued_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (tenant_id, id), UNIQUE (tenant_id, payroll_line_id),
  FOREIGN KEY (tenant_id, payroll_line_id) REFERENCES payroll_lines (tenant_id, id), FOREIGN KEY (tenant_id, file_id) REFERENCES file_objects (tenant_id, id));
CREATE TABLE performance_reviews (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), employee_id uuid NOT NULL, reviewer_id uuid NOT NULL, period text NOT NULL, score numeric(3,1), notes text, PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, employee_id) REFERENCES employees (tenant_id, id));
CREATE TABLE training_records (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), employee_id uuid NOT NULL, course text NOT NULL, completed_on date, expires_on date, PRIMARY KEY (tenant_id, id), FOREIGN KEY (tenant_id, employee_id) REFERENCES employees (tenant_id, id));
CREATE TABLE employee_documents (tenant_id uuid NOT NULL, id uuid NOT NULL DEFAULT gen_random_uuid(), employee_id uuid NOT NULL, doc_type text NOT NULL, file_id uuid NOT NULL, delete_after date NOT NULL, PRIMARY KEY (tenant_id, id),
  FOREIGN KEY (tenant_id, employee_id) REFERENCES employees (tenant_id, id), FOREIGN KEY (tenant_id, file_id) REFERENCES file_objects (tenant_id, id));
SELECT app.protect('designations'); SELECT app.protect('employees','property_id'); SELECT app.protect('shift_templates'); SELECT app.protect('employee_shifts','property_id'); SELECT app.protect('attendance_records','property_id', true);
SELECT app.protect('leave_policies'); SELECT app.protect('leave_balances'); SELECT app.protect('leave_requests'); SELECT app.protect('pay_components'); SELECT app.protect('salary_structures'); SELECT app.protect('payroll_runs');
SELECT app.protect('payroll_lines'); SELECT app.protect('payslips', NULL, true); SELECT app.protect('performance_reviews'); SELECT app.protect('training_records'); SELECT app.protect('employee_documents');
SELECT app.versioned('employees'); SELECT app.versioned('leave_requests'); SELECT app.versioned('payroll_runs');
