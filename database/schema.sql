-- SmartParcel PostgreSQL schema
-- Based on CdCF SmartParcel v2.0 (14-12-2026) and process diagrams 00-16.
-- This is the target relational schema. Apply to a NEW PostgreSQL database.
-- IDs are text UUIDs to remain compatible with the current FastAPI prototype.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS hubs (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  code varchar(20) NOT NULL UNIQUE,
  name varchar(120) NOT NULL,
  city varchar(120) NOT NULL,
  address varchar(255) NOT NULL DEFAULT '',
  capacity integer NOT NULL DEFAULT 0 CHECK (capacity >= 0),
  sorting_capacity_per_hour integer NOT NULL DEFAULT 0 CHECK (sorting_capacity_per_hour >= 0),
  number_of_docks integer NOT NULL DEFAULT 0 CHECK (number_of_docks >= 0),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- CORE: identity, access control, partners, employees and audit.
CREATE TABLE IF NOT EXISTS users (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  email varchar(255) NOT NULL UNIQUE,
  password_hash text NOT NULL,
  full_name varchar(160) NOT NULL,
  phone varchar(30),
  is_active boolean NOT NULL DEFAULT true,
  failed_login_count integer NOT NULL DEFAULT 0 CHECK (failed_login_count >= 0),
  locked_until timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS roles (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  code varchar(50) NOT NULL UNIQUE,
  label varchar(100) NOT NULL
);
CREATE TABLE IF NOT EXISTS permissions (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  code varchar(100) NOT NULL UNIQUE,
  label varchar(160) NOT NULL
);
CREATE TABLE IF NOT EXISTS user_roles (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  user_id varchar(36) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role_id varchar(36) NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
  hub_id varchar(36) REFERENCES hubs(id),
  partner_id varchar(36)
);
CREATE TABLE IF NOT EXISTS role_permissions (
  role_id varchar(36) NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
  permission_id varchar(36) NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
  PRIMARY KEY(role_id, permission_id)
);
CREATE TABLE IF NOT EXISTS partners (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  partner_type varchar(20) NOT NULL CHECK (partner_type IN ('MERCHANT','SUPPLIER','CARRIER','SUBCONTRACTOR')),
  legal_name varchar(180) NOT NULL,
  ice varchar(30) UNIQUE,
  rc_number varchar(40),
  email varchar(255),
  phone varchar(30),
  address text,
  city varchar(120),
  approval_status varchar(20) NOT NULL DEFAULT 'PENDING' CHECK (approval_status IN ('PENDING','APPROVED','REJECTED','SUSPENDED')),
  rejection_reason text,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS partner_users (
  partner_id varchar(36) NOT NULL REFERENCES partners(id) ON DELETE CASCADE,
  user_id varchar(36) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  PRIMARY KEY(partner_id,user_id)
);
CREATE TABLE IF NOT EXISTS employees (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  user_id varchar(36) UNIQUE REFERENCES users(id),
  employee_number varchar(40) NOT NULL UNIQUE,
  hub_id varchar(36) REFERENCES hubs(id),
  job_title varchar(120),
  is_active boolean NOT NULL DEFAULT true
);
CREATE TABLE IF NOT EXISTS notifications (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  user_id varchar(36) REFERENCES users(id),
  partner_id varchar(36) REFERENCES partners(id),
  title varchar(180) NOT NULL,
  message text NOT NULL,
  channel varchar(20) NOT NULL DEFAULT 'IN_APP',
  read_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS audit_logs (
  id bigserial PRIMARY KEY,
  actor_user_id varchar(36) REFERENCES users(id),
  action varchar(100) NOT NULL,
  entity_type varchar(80) NOT NULL,
  entity_id varchar(80),
  before_data jsonb,
  after_data jsonb,
  ip_address inet,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS idempotency_keys (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  idempotency_key varchar(160) NOT NULL UNIQUE,
  operation varchar(100) NOT NULL,
  response_body jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- M1 E-COMMERCE: services, contracts, versioned tariffs, quotations and orders.
CREATE TABLE IF NOT EXISTS services (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  code varchar(40) NOT NULL UNIQUE,
  name varchar(120) NOT NULL,
  description text,
  is_active boolean NOT NULL DEFAULT true
);
CREATE TABLE IF NOT EXISTS service_options (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  service_id varchar(36) NOT NULL REFERENCES services(id),
  code varchar(40) NOT NULL,
  name varchar(120) NOT NULL,
  price_delta numeric(12,2) NOT NULL DEFAULT 0,
  UNIQUE(service_id,code)
);
CREATE TABLE IF NOT EXISTS contracts (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  merchant_id varchar(36) NOT NULL REFERENCES partners(id),
  contract_number varchar(60) NOT NULL UNIQUE,
  start_date date NOT NULL,
  end_date date,
  settlement_cycle varchar(20) NOT NULL DEFAULT 'WEEKLY',
  allow_cod_compensation boolean NOT NULL DEFAULT false,
  status varchar(20) NOT NULL DEFAULT 'DRAFT',
  CHECK (end_date IS NULL OR end_date >= start_date)
);
CREATE TABLE IF NOT EXISTS tariff_versions (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  contract_id varchar(36) REFERENCES contracts(id),
  version_number integer NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT','PENDING_APPROVAL','PUBLISHED','REJECTED','EXPIRED')),
  valid_from date NOT NULL,
  valid_to date,
  approved_by varchar(36) REFERENCES users(id),
  published_at timestamptz,
  UNIQUE(contract_id,version_number),
  CHECK (valid_to IS NULL OR valid_to >= valid_from)
);
CREATE TABLE IF NOT EXISTS tariff_rules (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  tariff_version_id varchar(36) NOT NULL REFERENCES tariff_versions(id) ON DELETE CASCADE,
  service_id varchar(36) NOT NULL REFERENCES services(id),
  zone_code varchar(50) NOT NULL,
  min_weight_kg numeric(10,3) NOT NULL DEFAULT 0 CHECK (min_weight_kg >= 0),
  max_weight_kg numeric(10,3),
  base_price numeric(12,2) NOT NULL CHECK (base_price >= 0),
  fuel_share numeric(6,4) NOT NULL DEFAULT 0 CHECK (fuel_share BETWEEN 0 AND 1),
  fuel_reference_price numeric(10,3),
  surcharge numeric(12,2) NOT NULL DEFAULT 0,
  UNIQUE(tariff_version_id,service_id,zone_code,min_weight_kg),
  CHECK (max_weight_kg IS NULL OR max_weight_kg > min_weight_kg)
);
CREATE TABLE IF NOT EXISTS quotations (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  reference varchar(40) NOT NULL UNIQUE,
  merchant_id varchar(36) NOT NULL REFERENCES partners(id),
  tariff_version_id varchar(36) REFERENCES tariff_versions(id),
  status varchar(20) NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT','SENT','ACCEPTED','REJECTED','EXPIRED')),
  subtotal_ht numeric(12,2) NOT NULL DEFAULT 0,
  options_total numeric(12,2) NOT NULL DEFAULT 0,
  discount numeric(12,2) NOT NULL DEFAULT 0,
  total_ht numeric(12,2) NOT NULL DEFAULT 0,
  valid_until timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS quotation_lines (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  quotation_id varchar(36) NOT NULL REFERENCES quotations(id) ON DELETE CASCADE,
  service_id varchar(36) NOT NULL REFERENCES services(id),
  weight_kg numeric(10,3) NOT NULL CHECK (weight_kg > 0),
  volume_m3 numeric(12,6) NOT NULL DEFAULT 0,
  base_price numeric(12,2) NOT NULL,
  options_amount numeric(12,2) NOT NULL DEFAULT 0,
  line_total numeric(12,2) NOT NULL
);
CREATE TABLE IF NOT EXISTS orders (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  reference varchar(40) NOT NULL UNIQUE,
  merchant_id varchar(36) NOT NULL REFERENCES partners(id),
  quotation_id varchar(36) REFERENCES quotations(id),
  status varchar(30) NOT NULL DEFAULT 'CONFIRMED',
  payment_mode varchar(30) NOT NULL CHECK (payment_mode IN ('PREPAID','PAID_BY_SENDER','DUE_BY_RECIPIENT','PERIODIC_INVOICE')),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS shipments (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  reference varchar(40) NOT NULL UNIQUE,
  order_id varchar(36) REFERENCES orders(id),
  merchant_id varchar(36) REFERENCES partners(id),
  merchant_name varchar(160) NOT NULL DEFAULT '',
  origin_hub_id varchar(36) NOT NULL REFERENCES hubs(id),
  destination_hub_id varchar(36) NOT NULL REFERENCES hubs(id),
  destination_city varchar(120) NOT NULL,
  recipient_name varchar(160),
  recipient_phone varchar(30),
  delivery_address text,
  cod_expected numeric(12,2) NOT NULL DEFAULT 0 CHECK (cod_expected >= 0),
  service_code varchar(40),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS parcels (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  barcode varchar(80) NOT NULL UNIQUE,
  shipment_id varchar(36) NOT NULL REFERENCES shipments(id) ON DELETE CASCADE,
  weight_kg numeric(10,3) NOT NULL CHECK (weight_kg > 0),
  length_cm numeric(10,2) NOT NULL DEFAULT 0 CHECK (length_cm >= 0),
  width_cm numeric(10,2) NOT NULL DEFAULT 0 CHECK (width_cm >= 0),
  height_cm numeric(10,2) NOT NULL DEFAULT 0 CHECK (height_cm >= 0),
  status varchar(40) NOT NULL DEFAULT 'CREATED',
  current_hub_id varchar(36) REFERENCES hubs(id),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- M2 MESSAGERIE: pickup, route legs, hub receipt, sorting, incidents, delivery, returns and traceability.
CREATE TABLE IF NOT EXISTS pickup_requests (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  merchant_id varchar(36) REFERENCES partners(id),
  merchant_name varchar(160) NOT NULL,
  address text NOT NULL,
  requested_date timestamptz NOT NULL,
  time_window varchar(80) NOT NULL DEFAULT '',
  assigned_hub_id varchar(36) NOT NULL REFERENCES hubs(id),
  status varchar(30) NOT NULL DEFAULT 'REQUESTED',
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS pickup_shipments (
  pickup_request_id varchar(36) NOT NULL REFERENCES pickup_requests(id) ON DELETE CASCADE,
  shipment_id varchar(36) NOT NULL REFERENCES shipments(id),
  pickup_result varchar(30) NOT NULL DEFAULT 'PENDING',
  PRIMARY KEY(pickup_request_id,shipment_id)
);
CREATE TABLE IF NOT EXISTS shipment_legs (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  shipment_id varchar(36) NOT NULL REFERENCES shipments(id),
  sequence_no integer NOT NULL CHECK (sequence_no > 0),
  leg_type varchar(20) NOT NULL CHECK (leg_type IN ('PICKUP','TRANSFER','DELIVERY','RETURN')),
  origin_hub_id varchar(36) REFERENCES hubs(id),
  destination_hub_id varchar(36) REFERENCES hubs(id),
  status varchar(30) NOT NULL DEFAULT 'PENDING',
  UNIQUE(shipment_id,sequence_no)
);
CREATE TABLE IF NOT EXISTS hub_receipts (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  hub_id varchar(36) NOT NULL REFERENCES hubs(id),
  received_by varchar(120) NOT NULL DEFAULT 'Agent',
  status varchar(30) NOT NULL DEFAULT 'IN_PROGRESS',
  started_at timestamptz NOT NULL DEFAULT now(),
  completed_at timestamptz
);
CREATE TABLE IF NOT EXISTS hub_receipt_items (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  receipt_id varchar(36) NOT NULL REFERENCES hub_receipts(id) ON DELETE CASCADE,
  parcel_id varchar(36) NOT NULL REFERENCES parcels(id),
  receipt_result varchar(30) NOT NULL DEFAULT 'CONFORME',
  measured_weight_kg numeric(10,3),
  notes text NOT NULL DEFAULT '',
  scanned_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(receipt_id,parcel_id)
);
CREATE TABLE IF NOT EXISTS sort_assignments (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  parcel_id varchar(36) NOT NULL REFERENCES parcels(id),
  hub_id varchar(36) NOT NULL REFERENCES hubs(id),
  destination_zone varchar(60),
  next_hub_id varchar(36) REFERENCES hubs(id),
  grouping_unit varchar(80),
  sorted_by varchar(36) REFERENCES users(id),
  sorted_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS incidents (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  parcel_id varchar(36) REFERENCES parcels(id),
  hub_id varchar(36) REFERENCES hubs(id),
  incident_type varchar(40) NOT NULL CHECK (incident_type IN ('MISSING','DAMAGED','WEIGHT_GAP','DELAY','OTHER')),
  description text NOT NULL,
  status varchar(20) NOT NULL DEFAULT 'OPEN',
  reported_by varchar(36) REFERENCES users(id),
  resolved_by varchar(36) REFERENCES users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  resolved_at timestamptz
);
CREATE TABLE IF NOT EXISTS delivery_attempts (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  parcel_id varchar(36) NOT NULL REFERENCES parcels(id),
  driver_name varchar(120) NOT NULL DEFAULT '',
  attempt_number integer NOT NULL DEFAULT 1 CHECK (attempt_number > 0),
  result varchar(20) NOT NULL CHECK (result IN ('DELIVERED','FAILED')),
  failure_reason varchar(255) NOT NULL DEFAULT '',
  cod_expected numeric(12,2) NOT NULL DEFAULT 0,
  cod_collected numeric(12,2) NOT NULL DEFAULT 0,
  attempted_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS proofs_of_delivery (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  attempt_id varchar(36) NOT NULL UNIQUE REFERENCES delivery_attempts(id),
  recipient_name varchar(160) NOT NULL,
  confirmation_code varchar(40),
  photo_url varchar(500),
  signature_reference varchar(500),
  delivered_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS return_requests (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  shipment_id varchar(36) NOT NULL REFERENCES shipments(id),
  reason varchar(255) NOT NULL,
  status varchar(30) NOT NULL DEFAULT 'REQUESTED',
  approved_by varchar(36) REFERENCES users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS return_items (
  return_request_id varchar(36) NOT NULL REFERENCES return_requests(id) ON DELETE CASCADE,
  parcel_id varchar(36) NOT NULL REFERENCES parcels(id),
  condition_note text,
  PRIMARY KEY(return_request_id,parcel_id)
);
CREATE TABLE IF NOT EXISTS tracking_events (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  parcel_id varchar(36) NOT NULL REFERENCES parcels(id),
  event_type varchar(50) NOT NULL,
  hub_id varchar(36) REFERENCES hubs(id),
  actor_user_id varchar(36) REFERENCES users(id),
  notes text NOT NULL DEFAULT '',
  event_time timestamptz NOT NULL DEFAULT now(),
  recorded_at timestamptz NOT NULL DEFAULT now(),
  external_event_key varchar(160) UNIQUE
);

-- M3 TRANSPORT: vehicles, drivers, needs, plans, approval, trips, GPS and subcontracting.
CREATE TABLE IF NOT EXISTS drivers (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  employee_id varchar(36) REFERENCES employees(id),
  driver_name varchar(160) NOT NULL,
  license_number varchar(60) NOT NULL UNIQUE,
  license_valid_until date,
  home_hub_id varchar(36) REFERENCES hubs(id),
  availability_status varchar(20) NOT NULL DEFAULT 'AVAILABLE'
);
CREATE TABLE IF NOT EXISTS vehicles (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  registration_number varchar(30) NOT NULL UNIQUE,
  vehicle_type varchar(60) NOT NULL,
  home_hub_id varchar(36) REFERENCES hubs(id),
  payload_capacity_kg numeric(12,2) NOT NULL CHECK (payload_capacity_kg > 0),
  volume_capacity_m3 numeric(12,3) NOT NULL CHECK (volume_capacity_m3 > 0),
  fuel_c0_l_100km numeric(8,3),
  fuel_rate_r numeric(8,3),
  status varchar(20) NOT NULL DEFAULT 'AVAILABLE',
  maintenance_due date
);
CREATE TABLE IF NOT EXISTS transport_needs (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  need_type varchar(20) NOT NULL CHECK (need_type IN ('PICKUP','TRANSFER','DELIVERY','RETURN')),
  origin_hub_id varchar(36) REFERENCES hubs(id),
  destination_hub_id varchar(36) REFERENCES hubs(id),
  planned_date date NOT NULL,
  total_weight_kg numeric(12,2) NOT NULL DEFAULT 0,
  total_volume_m3 numeric(12,3) NOT NULL DEFAULT 0,
  priority varchar(20) NOT NULL DEFAULT 'NORMAL',
  status varchar(20) NOT NULL DEFAULT 'OPEN'
);
CREATE TABLE IF NOT EXISTS route_plans (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  reference varchar(40) NOT NULL UNIQUE,
  hub_id varchar(36) REFERENCES hubs(id),
  plan_date date NOT NULL,
  method varchar(40) NOT NULL DEFAULT 'NEAREST_NEIGHBOR',
  status varchar(20) NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT','SIMULATED','APPROVED','REJECTED','CANCELLED')),
  distance_km numeric(12,2) NOT NULL DEFAULT 0,
  estimated_cost numeric(12,2) NOT NULL DEFAULT 0,
  created_by varchar(36) REFERENCES users(id),
  approved_by varchar(36) REFERENCES users(id),
  approved_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS route_plan_stops (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  route_plan_id varchar(36) NOT NULL REFERENCES route_plans(id) ON DELETE CASCADE,
  stop_sequence integer NOT NULL CHECK (stop_sequence > 0),
  address text NOT NULL,
  city varchar(120) NOT NULL,
  latitude numeric(10,7),
  longitude numeric(10,7),
  shipment_id varchar(36) REFERENCES shipments(id),
  UNIQUE(route_plan_id,stop_sequence)
);
CREATE TABLE IF NOT EXISTS trips (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  reference varchar(40) NOT NULL UNIQUE,
  route_plan_id varchar(36) NOT NULL REFERENCES route_plans(id),
  vehicle_id varchar(36) REFERENCES vehicles(id),
  driver_id varchar(36) REFERENCES drivers(id),
  origin_hub_id varchar(36) REFERENCES hubs(id),
  destination_hub_id varchar(36) REFERENCES hubs(id),
  status varchar(20) NOT NULL DEFAULT 'PLANNED',
  departed_at timestamptz,
  arrived_at timestamptz,
  CHECK (status NOT IN ('READY','IN_PROGRESS','COMPLETED') OR route_plan_id IS NOT NULL)
);
CREATE TABLE IF NOT EXISTS trip_parcels (
  trip_id varchar(36) NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
  parcel_id varchar(36) NOT NULL REFERENCES parcels(id),
  PRIMARY KEY(trip_id,parcel_id)
);
CREATE TABLE IF NOT EXISTS gps_positions (
  id bigserial PRIMARY KEY,
  trip_id varchar(36) NOT NULL REFERENCES trips(id),
  latitude numeric(10,7) NOT NULL,
  longitude numeric(10,7) NOT NULL,
  accuracy_m numeric(8,2),
  recorded_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS subcontractors (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  partner_id varchar(36) NOT NULL REFERENCES partners(id),
  contract_reference varchar(60) NOT NULL UNIQUE,
  pricing_mode varchar(20) NOT NULL CHECK (pricing_mode IN ('PER_TRIP','PER_KM','FLAT_RATE')),
  agreed_rate numeric(12,2) NOT NULL CHECK (agreed_rate >= 0),
  valid_from date NOT NULL,
  valid_to date,
  status varchar(20) NOT NULL DEFAULT 'ACTIVE'
);

-- M4 PURCHASES: suppliers, items, hub stocks, purchase requests, orders and receipts.
CREATE TABLE IF NOT EXISTS items (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  sku varchar(60) NOT NULL UNIQUE,
  name varchar(160) NOT NULL,
  unit varchar(20) NOT NULL DEFAULT 'UNIT',
  reorder_threshold numeric(12,3) NOT NULL DEFAULT 0 CHECK (reorder_threshold >= 0),
  is_active boolean NOT NULL DEFAULT true
);
CREATE TABLE IF NOT EXISTS stock_levels (
  item_id varchar(36) NOT NULL REFERENCES items(id),
  hub_id varchar(36) NOT NULL REFERENCES hubs(id),
  quantity numeric(12,3) NOT NULL DEFAULT 0 CHECK (quantity >= 0),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY(item_id,hub_id)
);
CREATE TABLE IF NOT EXISTS purchase_requests (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  reference varchar(40) NOT NULL UNIQUE,
  item_id varchar(36) NOT NULL REFERENCES items(id),
  hub_id varchar(36) NOT NULL REFERENCES hubs(id),
  requested_quantity numeric(12,3) NOT NULL CHECK (requested_quantity > 0),
  needed_by date,
  reason text,
  status varchar(20) NOT NULL DEFAULT 'DRAFT',
  requested_by varchar(36) REFERENCES users(id),
  approved_by varchar(36) REFERENCES users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS purchase_orders (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  reference varchar(40) NOT NULL UNIQUE,
  supplier_id varchar(36) NOT NULL REFERENCES partners(id),
  status varchar(20) NOT NULL DEFAULT 'DRAFT',
  total_amount numeric(12,2) NOT NULL DEFAULT 0,
  ordered_at timestamptz,
  created_by varchar(36) REFERENCES users(id)
);
CREATE TABLE IF NOT EXISTS purchase_order_lines (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  purchase_order_id varchar(36) NOT NULL REFERENCES purchase_orders(id) ON DELETE CASCADE,
  item_id varchar(36) NOT NULL REFERENCES items(id),
  quantity numeric(12,3) NOT NULL CHECK (quantity > 0),
  unit_price numeric(12,2) NOT NULL CHECK (unit_price >= 0)
);
CREATE TABLE IF NOT EXISTS goods_receipts (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  purchase_order_id varchar(36) NOT NULL REFERENCES purchase_orders(id),
  hub_id varchar(36) NOT NULL REFERENCES hubs(id),
  received_at timestamptz NOT NULL DEFAULT now(),
  received_by varchar(36) REFERENCES users(id),
  notes text
);
CREATE TABLE IF NOT EXISTS goods_receipt_lines (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  goods_receipt_id varchar(36) NOT NULL REFERENCES goods_receipts(id) ON DELETE CASCADE,
  purchase_order_line_id varchar(36) NOT NULL REFERENCES purchase_order_lines(id),
  received_quantity numeric(12,3) NOT NULL CHECK (received_quantity >= 0)
);

-- M5 FINANCE: invoices, COD, cash controls, merchant settlements, expenses and budgets.
CREATE TABLE IF NOT EXISTS invoices (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  reference varchar(40) NOT NULL UNIQUE,
  merchant_id varchar(36) NOT NULL REFERENCES partners(id),
  period_start date,
  period_end date,
  status varchar(20) NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT','ISSUED','PARTIALLY_PAID','PAID','CREDITED')),
  subtotal_ht numeric(12,2) NOT NULL DEFAULT 0,
  tax_amount numeric(12,2) NOT NULL DEFAULT 0,
  total_ttc numeric(12,2) NOT NULL DEFAULT 0,
  issued_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS invoice_lines (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  invoice_id varchar(36) NOT NULL REFERENCES invoices(id),
  shipment_id varchar(36) REFERENCES shipments(id),
  description text NOT NULL,
  quantity numeric(12,3) NOT NULL DEFAULT 1,
  unit_price numeric(12,2) NOT NULL,
  line_total numeric(12,2) NOT NULL
);
CREATE TABLE IF NOT EXISTS invoice_payments (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  invoice_id varchar(36) NOT NULL REFERENCES invoices(id),
  amount numeric(12,2) NOT NULL CHECK (amount > 0),
  payment_reference varchar(100),
  paid_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS cod_collections (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  parcel_id varchar(36) NOT NULL REFERENCES parcels(id),
  merchant_id varchar(36) NOT NULL REFERENCES partners(id),
  delivery_attempt_id varchar(36) REFERENCES delivery_attempts(id),
  expected_amount numeric(12,2) NOT NULL CHECK (expected_amount >= 0),
  collected_amount numeric(12,2) NOT NULL DEFAULT 0 CHECK (collected_amount >= 0),
  verification_status varchar(20) NOT NULL DEFAULT 'PENDING',
  collected_at timestamptz,
  UNIQUE(delivery_attempt_id)
);
CREATE TABLE IF NOT EXISTS cash_sessions (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  driver_id varchar(36) NOT NULL REFERENCES drivers(id),
  opened_at timestamptz NOT NULL DEFAULT now(),
  closed_at timestamptz,
  expected_amount numeric(12,2) NOT NULL DEFAULT 0,
  counted_amount numeric(12,2),
  variance_amount numeric(12,2),
  status varchar(20) NOT NULL DEFAULT 'OPEN',
  validated_by varchar(36) REFERENCES users(id),
);
CREATE TABLE IF NOT EXISTS cash_remittances (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  cash_session_id varchar(36) NOT NULL REFERENCES cash_sessions(id),
  amount numeric(12,2) NOT NULL CHECK (amount >= 0),
  received_by varchar(36) REFERENCES users(id),
  reference varchar(100),
  remitted_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS merchant_settlements (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  reference varchar(40) NOT NULL UNIQUE,
  merchant_id varchar(36) NOT NULL REFERENCES partners(id),
  period_start date NOT NULL,
  period_end date NOT NULL,
  cod_gross numeric(12,2) NOT NULL DEFAULT 0,
  eligible_cod numeric(12,2) NOT NULL DEFAULT 0,
  fees_compensated numeric(12,2) NOT NULL DEFAULT 0,
  approved_adjustments numeric(12,2) NOT NULL DEFAULT 0,
  net_amount numeric(12,2) NOT NULL DEFAULT 0,
  status varchar(20) NOT NULL DEFAULT 'PREPARED' CHECK (status IN ('PREPARED','APPROVED','SENT','CONFIRMED','FAILED')),
  approved_by varchar(36) REFERENCES users(id),
  bank_reference varchar(100),
  paid_at timestamptz,
  CHECK (period_end >= period_start)
);
CREATE TABLE IF NOT EXISTS expenses (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  trip_id varchar(36) REFERENCES trips(id),
  hub_id varchar(36) REFERENCES hubs(id),
  category varchar(60) NOT NULL,
  description text,
  amount numeric(12,2) NOT NULL CHECK (amount >= 0),
  status varchar(20) NOT NULL DEFAULT 'PENDING',
  approved_by varchar(36) REFERENCES users(id),
  incurred_at date NOT NULL DEFAULT CURRENT_DATE
);
CREATE TABLE IF NOT EXISTS budgets (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  hub_id varchar(36) REFERENCES hubs(id),
  activity varchar(100) NOT NULL,
  period_start date NOT NULL,
  period_end date NOT NULL,
  allocated_amount numeric(12,2) NOT NULL CHECK (allocated_amount >= 0),
  committed_amount numeric(12,2) NOT NULL DEFAULT 0,
  actual_amount numeric(12,2) NOT NULL DEFAULT 0,
  CHECK (period_end >= period_start)
);
CREATE TABLE IF NOT EXISTS cost_allocations (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  expense_id varchar(36) NOT NULL REFERENCES expenses(id),
  parcel_id varchar(36) REFERENCES parcels(id),
  shipment_id varchar(36) REFERENCES shipments(id),
  activity varchar(80) NOT NULL,
  allocated_amount numeric(12,2) NOT NULL,
  allocation_method varchar(30) NOT NULL DEFAULT 'ABC'
);

-- M6 DATA: KPI definitions/snapshots, forecasts and human-approved recommendations.
CREATE TABLE IF NOT EXISTS kpi_definitions (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  code varchar(60) NOT NULL UNIQUE,
  name varchar(160) NOT NULL,
  definition text NOT NULL,
  unit varchar(30) NOT NULL,
  periodicity varchar(20) NOT NULL,
  target_value numeric(14,4),
  warning_threshold numeric(14,4),
  calculation_version varchar(30) NOT NULL DEFAULT '1.0',
  is_active boolean NOT NULL DEFAULT true
);
CREATE TABLE IF NOT EXISTS kpi_snapshots (
  id bigserial PRIMARY KEY,
  kpi_id varchar(36) NOT NULL REFERENCES kpi_definitions(id),
  period_start date NOT NULL,
  period_end date NOT NULL,
  hub_id varchar(36) REFERENCES hubs(id),
  merchant_id varchar(36) REFERENCES partners(id),
  value numeric(16,4) NOT NULL,
  calculated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(kpi_id,period_start,period_end,hub_id,merchant_id)
);
CREATE TABLE IF NOT EXISTS forecasts (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  metric_code varchar(60) NOT NULL,
  scope_code varchar(80) NOT NULL,
  model_name varchar(100) NOT NULL,
  horizon_start date NOT NULL,
  horizon_end date NOT NULL,
  predicted_values jsonb NOT NULL,
  actual_values jsonb,
  wape numeric(10,4),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS recommendations (
  id varchar(36) PRIMARY KEY DEFAULT gen_random_uuid()::text,
  module_code varchar(20) NOT NULL,
  recommendation_type varchar(60) NOT NULL,
  rationale text NOT NULL,
  expected_gain numeric(14,2),
  status varchar(20) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING','APPROVED','REJECTED','APPLIED')),
  proposed_by varchar(36) REFERENCES users(id),
  reviewed_by varchar(36) REFERENCES users(id),
  reviewed_at timestamptz,
  applied_at timestamptz,
  measured_gain numeric(14,2)
);

-- Indexes for common search, tracking, operational and analytical screens.
CREATE UNIQUE INDEX IF NOT EXISTS ux_user_roles_scope ON user_roles(user_id,role_id,COALESCE(hub_id,''),COALESCE(partner_id,''));
CREATE INDEX IF NOT EXISTS ix_parcels_status ON parcels(status);
CREATE INDEX IF NOT EXISTS ix_shipments_merchant ON shipments(merchant_id);
CREATE INDEX IF NOT EXISTS ix_tracking_parcel_time ON tracking_events(parcel_id,event_time DESC);
CREATE INDEX IF NOT EXISTS ix_pickups_hub_date ON pickup_requests(assigned_hub_id,requested_date);
CREATE INDEX IF NOT EXISTS ix_trips_status ON trips(status);
CREATE INDEX IF NOT EXISTS ix_gps_trip_time ON gps_positions(trip_id,recorded_at DESC);
CREATE INDEX IF NOT EXISTS ix_incidents_status ON incidents(status,created_at DESC);
CREATE INDEX IF NOT EXISTS ix_cod_merchant_status ON cod_collections(merchant_id,verification_status);
CREATE INDEX IF NOT EXISTS ix_settlements_merchant_period ON merchant_settlements(merchant_id,period_start,period_end);
CREATE INDEX IF NOT EXISTS ix_audit_entity ON audit_logs(entity_type,entity_id,created_at DESC);

-- Initial hub network from the functional specification.
INSERT INTO hubs(code,name,city) VALUES
 ('HUB-CAS','Casablanca','Casablanca'),
 ('HUB-FES','Fès','Fès'),
 ('HUB-MAR','Marrakech','Marrakech')
ON CONFLICT (code) DO NOTHING;

INSERT INTO roles(code,label) VALUES
 ('ADMIN','Administrateur'),
 ('MERCHANT','Marchand'),
 ('ACCOUNT_MANAGER','Responsable des comptes'),
 ('HUB_AGENT','Agent de hub'),
 ('TRANSPORT_MANAGER','Exploitation transport'),
 ('DRIVER','Livreur'),
 ('PURCHASING_MANAGER','Responsable d’achat'),
 ('FINANCE_MANAGER','Responsable finance'),
 ('DATA_ENGINEER','Ingénieur data')
ON CONFLICT (code) DO NOTHING;
