-- Exact DDL from active SQLite v5 on Mac mini; no data.

CREATE TABLE accepted_exceptions (
 id TEXT PRIMARY KEY, service_id TEXT NOT NULL REFERENCES services(id),
 rule_code TEXT NOT NULL, target_ci_id TEXT REFERENCES cis(id), approved_by TEXT NOT NULL REFERENCES owners(id),
 starts_at TEXT NOT NULL, ends_at TEXT NOT NULL, rationale TEXT NOT NULL, CHECK(ends_at>starts_at)
);

CREATE TABLE application_profiles (
 application_id TEXT PRIMARY KEY REFERENCES business_applications(id),
 delivery TEXT NOT NULL CHECK(delivery IN ('multi_tier','saas','scheduled','single_vm','shared_platform','pilot','legacy')),
 lifecycle TEXT NOT NULL CHECK(lifecycle IN ('active','planned','retiring','retired')),
 expected_runtime TEXT NOT NULL, resilience TEXT NOT NULL
);

CREATE TABLE attribute_evidence (
 observation_id TEXT NOT NULL REFERENCES observations(id), field TEXT NOT NULL, value TEXT NOT NULL,
 PRIMARY KEY(observation_id,field)
);

CREATE TABLE attribute_source_policy (
 class_id TEXT NOT NULL REFERENCES classes(id), field TEXT NOT NULL, source_id TEXT NOT NULL REFERENCES sources(id),
 priority INTEGER NOT NULL CHECK(priority>=1), max_age_hours INTEGER NOT NULL CHECK(max_age_hours>=1),
 PRIMARY KEY(class_id,field,source_id)
);

CREATE TABLE backup_evidence (
 id TEXT PRIMARY KEY, job_id TEXT NOT NULL REFERENCES backup_jobs(id), activity TEXT NOT NULL CHECK(activity IN('backup','restore')),
 status TEXT NOT NULL CHECK(status IN('passed','failed')), observed_at TEXT NOT NULL, source_id TEXT NOT NULL REFERENCES sources(id)
);

CREATE TABLE backup_jobs (
 id TEXT PRIMARY KEY, service_id TEXT NOT NULL REFERENCES services(id), target_ci_id TEXT NOT NULL REFERENCES cis(id),
 repository_ci_id TEXT NOT NULL REFERENCES cis(id), enabled INTEGER NOT NULL CHECK(enabled IN(0,1))
);

CREATE TABLE business_applications(
        id TEXT PRIMARY KEY, name TEXT NOT NULL COLLATE NOCASE UNIQUE,
        capability TEXT NOT NULL, owner_id TEXT NOT NULL REFERENCES owners(id));

CREATE TABLE canonical_attribute (
 ci_id TEXT NOT NULL REFERENCES cis(id), field TEXT NOT NULL, value TEXT NOT NULL,
 selected_observation_id TEXT NOT NULL REFERENCES observations(id), changed_at TEXT NOT NULL,
 PRIMARY KEY(ci_id,field)
);

CREATE TABLE certification_checks (
 id TEXT PRIMARY KEY, service_id TEXT NOT NULL REFERENCES services(id), assignment_role TEXT NOT NULL,
 certified_by TEXT NOT NULL REFERENCES owners(id), confirmed_at TEXT NOT NULL,
 expires_at TEXT NOT NULL, CHECK(expires_at>confirmed_at)
);

CREATE TABLE change_expectations (
 change_id TEXT PRIMARY KEY REFERENCES changes(id), service_id TEXT NOT NULL REFERENCES services(id),
 expected_target_ci_id TEXT NOT NULL REFERENCES cis(id), verified_after TEXT NOT NULL
);

CREATE TABLE changes(id TEXT PRIMARY KEY,title TEXT NOT NULL,status TEXT NOT NULL CHECK(status IN ('planned','implemented','failed','cancelled')),severity TEXT NOT NULL,environment_id TEXT NOT NULL REFERENCES environments(id),ci_id TEXT NOT NULL REFERENCES cis(id),owner_id TEXT NOT NULL REFERENCES owners(id),opened_at TEXT NOT NULL);

CREATE TABLE ci_reconciliation_events (
  event_id TEXT PRIMARY KEY NOT NULL,
  observation_id TEXT NOT NULL UNIQUE REFERENCES source_asset_observations(observation_id),
  ci_id TEXT REFERENCES cis(id),
  reconciliation_identity TEXT,
  decided_at TEXT NOT NULL,
  decision TEXT NOT NULL CHECK (decision IN ('created','matched','unresolved')),
  method TEXT NOT NULL CHECK (method IN ('serial','source_key','hostname_fallback','none')),
  CHECK ((decision='unresolved' AND ci_id IS NULL AND reconciliation_identity IS NULL AND method='none')
      OR (decision<>'unresolved' AND ci_id IS NOT NULL AND reconciliation_identity IS NOT NULL AND method<>'none'))
);

CREATE TABLE cis(id TEXT PRIMARY KEY,name TEXT NOT NULL,class_id TEXT NOT NULL REFERENCES classes(id),environment_id TEXT NOT NULL REFERENCES environments(id),status TEXT NOT NULL CHECK(status IN ('active','degraded','retired')),owner_id TEXT REFERENCES owners(id),service_id TEXT REFERENCES services(id),criticality TEXT NOT NULL CHECK(criticality IN ('P1','P2','P3')),asset_tag TEXT UNIQUE,attributes TEXT NOT NULL CHECK(json_valid(attributes)),UNIQUE(name,environment_id));

CREATE TABLE classes(id TEXT PRIMARY KEY,name TEXT NOT NULL UNIQUE,parent_id TEXT REFERENCES classes(id));

CREATE TABLE compute_pools(id TEXT PRIMARY KEY,site_id TEXT NOT NULL REFERENCES sites(id),environment_id TEXT NOT NULL REFERENCES environments(id),name TEXT NOT NULL,technology TEXT NOT NULL);

CREATE TABLE discovery_coverage (
 ci_id TEXT NOT NULL REFERENCES cis(id), source_id TEXT NOT NULL REFERENCES sources(id),
 scope TEXT NOT NULL, max_age_hours INTEGER NOT NULL CHECK(max_age_hours>0), PRIMARY KEY(ci_id,source_id)
);

CREATE TABLE environments(id TEXT PRIMARY KEY,name TEXT NOT NULL UNIQUE);

CREATE TABLE incidents(id TEXT PRIMARY KEY,title TEXT NOT NULL,status TEXT NOT NULL CHECK(status IN ('open','investigating','resolved')),severity TEXT NOT NULL,environment_id TEXT NOT NULL REFERENCES environments(id),ci_id TEXT NOT NULL REFERENCES cis(id),owner_id TEXT NOT NULL REFERENCES owners(id),opened_at TEXT NOT NULL);

CREATE TABLE job_runs (
 id TEXT PRIMARY KEY, job_id TEXT NOT NULL REFERENCES scheduled_jobs(id), started_at TEXT NOT NULL,
 status TEXT NOT NULL CHECK(status IN('success','failed')), source_id TEXT NOT NULL REFERENCES sources(id)
);

CREATE TABLE machine_inventory(
 ci_id TEXT PRIMARY KEY REFERENCES cis(id),
 fqdn TEXT NOT NULL UNIQUE,
 site_id TEXT NOT NULL REFERENCES sites(id),pool_id TEXT NOT NULL REFERENCES compute_pools(id),
 zone TEXT NOT NULL,role_code TEXT NOT NULL,role TEXT NOT NULL,private_ipv4 TEXT UNIQUE,
 os_product TEXT NOT NULL,os_release TEXT NOT NULL,
 cpu_count INTEGER NOT NULL CHECK(cpu_count>0),ram_gib INTEGER NOT NULL CHECK(ram_gib>0),disk_gib INTEGER NOT NULL CHECK(disk_gib>0),
 power_state TEXT NOT NULL CHECK(power_state IN ('running','standby','powered off','unknown')),rack TEXT
);

CREATE TABLE machine_labels(
        ci_id TEXT PRIMARY KEY REFERENCES machine_inventory(ci_id), ops_label TEXT NOT NULL UNIQUE,
        callsign TEXT COLLATE NOCASE UNIQUE);

CREATE TABLE observations(id TEXT PRIMARY KEY,ci_id TEXT NOT NULL REFERENCES cis(id),source_id TEXT NOT NULL REFERENCES sources(id),external_key TEXT NOT NULL,observed_at TEXT NOT NULL,reported_version TEXT,reported_owner TEXT,payload TEXT NOT NULL CHECK(json_valid(payload)),UNIQUE(source_id,external_key,observed_at));

CREATE TABLE owners(id TEXT PRIMARY KEY,name TEXT NOT NULL UNIQUE);

CREATE TABLE physical_asset_registry (
  asset_id TEXT PRIMARY KEY NOT NULL,
  manufacturer TEXT NOT NULL,
  serial_number TEXT NOT NULL,
  ne_code TEXT NOT NULL,
  component_slot TEXT NOT NULL,
  service_id TEXT NOT NULL REFERENCES services(id),
  lifecycle_state TEXT NOT NULL CHECK (lifecycle_state IN ('in_service','retired')),
  recorded_at TEXT NOT NULL,
  UNIQUE(manufacturer,serial_number)
);

CREATE TABLE published_ci_images (
  ci_id TEXT NOT NULL REFERENCES cis(id),
  published_at TEXT NOT NULL,
  reported_hostname TEXT NOT NULL,
  ne_code TEXT,
  published_firmware TEXT,
  selected_event_id TEXT NOT NULL UNIQUE REFERENCES ci_reconciliation_events(event_id),
  PRIMARY KEY(ci_id,published_at)
);

CREATE TABLE published_routes (
 id TEXT PRIMARY KEY, service_id TEXT NOT NULL REFERENCES services(id),
 ingress_ci_id TEXT NOT NULL REFERENCES cis(id), alias TEXT NOT NULL UNIQUE
);

CREATE TABLE quality_work_items (
 id TEXT PRIMARY KEY, rule_code TEXT NOT NULL, scope_key TEXT NOT NULL,
 opened_at TEXT NOT NULL, assigned_to TEXT NOT NULL REFERENCES owners(id), due_at TEXT NOT NULL,
 state TEXT NOT NULL CHECK(state IN ('triage','requested','responded','verified','closed')),
 CHECK(due_at>=opened_at), UNIQUE(rule_code,scope_key)
);

CREATE TABLE quality_work_log (
 work_id TEXT NOT NULL REFERENCES quality_work_items(id), at TEXT NOT NULL,
 actor_id TEXT NOT NULL REFERENCES owners(id), action TEXT NOT NULL, note TEXT NOT NULL,
 PRIMARY KEY(work_id,at)
);

CREATE TABLE recovery_policies (
 service_id TEXT PRIMARY KEY REFERENCES services(id), backup_max_age_hours INTEGER NOT NULL, restore_max_age_days INTEGER NOT NULL
);

CREATE TABLE relationship_types(id TEXT PRIMARY KEY,label TEXT NOT NULL,inverse_label TEXT NOT NULL);

CREATE TABLE relationships(source_id TEXT NOT NULL REFERENCES cis(id),target_id TEXT NOT NULL REFERENCES cis(id),type_id TEXT NOT NULL REFERENCES relationship_types(id),PRIMARY KEY(source_id,target_id,type_id),CHECK(source_id<>target_id));

CREATE TABLE route_observations (
 id TEXT PRIMARY KEY, route_id TEXT NOT NULL REFERENCES published_routes(id),
 capture_id TEXT NOT NULL REFERENCES source_runs(id), target_ci_id TEXT NOT NULL REFERENCES cis(id),
 observed_at TEXT NOT NULL, request_count INTEGER NOT NULL CHECK(request_count>=0), UNIQUE(route_id,capture_id,target_ci_id)
);

CREATE TABLE scheduled_jobs (
 id TEXT PRIMARY KEY, service_id TEXT NOT NULL REFERENCES services(id), runtime_ci_id TEXT NOT NULL REFERENCES cis(id),
 executes_on_ci_id TEXT NOT NULL REFERENCES cis(id), enabled INTEGER NOT NULL CHECK(enabled IN(0,1))
);

CREATE TABLE service_portfolio_links(
        service_id TEXT PRIMARY KEY REFERENCES services(id), application_id TEXT NOT NULL REFERENCES business_applications(id));

CREATE TABLE services(id TEXT PRIMARY KEY,name TEXT NOT NULL,owner_id TEXT NOT NULL REFERENCES owners(id),environment_id TEXT NOT NULL REFERENCES environments(id),criticality TEXT NOT NULL CHECK(criticality IN ('P1','P2','P3')),status TEXT NOT NULL,description TEXT NOT NULL);

CREATE TABLE sites(id TEXT PRIMARY KEY,name TEXT NOT NULL UNIQUE,location TEXT NOT NULL,kind TEXT NOT NULL);

CREATE TABLE source_asset_observations (
  observation_id TEXT PRIMARY KEY NOT NULL,
  source_id TEXT NOT NULL REFERENCES sources(id),
  source_record_key TEXT NOT NULL,
  captured_at TEXT NOT NULL,
  reported_hostname TEXT NOT NULL,
  reported_manufacturer TEXT,
  reported_serial TEXT,
  reported_firmware TEXT,
  UNIQUE(source_id,source_record_key,captured_at)
);

CREATE TABLE source_runs (
 id TEXT PRIMARY KEY, source_id TEXT NOT NULL REFERENCES sources(id), scope TEXT NOT NULL,
 started_at TEXT NOT NULL, completed_at TEXT NOT NULL,
 status TEXT NOT NULL CHECK(status IN ('complete','partial','failed')), detail TEXT NOT NULL, CHECK(completed_at>=started_at)
);

CREATE TABLE sources(id TEXT PRIMARY KEY,name TEXT NOT NULL,kind TEXT NOT NULL);

CREATE TABLE support_assignments (
 service_id TEXT NOT NULL REFERENCES services(id), role TEXT NOT NULL CHECK(role IN ('managed_by','support')),
 owner_id TEXT NOT NULL REFERENCES owners(id), valid_from TEXT NOT NULL, valid_to TEXT,
 PRIMARY KEY(service_id,role,valid_from), CHECK(valid_to IS NULL OR valid_to>valid_from)
);

CREATE TABLE support_group_registry (
 owner_id TEXT PRIMARY KEY REFERENCES owners(id),
 state TEXT NOT NULL CHECK(state IN ('active','retired')), successor_id TEXT REFERENCES owners(id)
);
