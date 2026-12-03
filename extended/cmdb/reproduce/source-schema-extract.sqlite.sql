CREATE TABLE business_applications(
        id TEXT PRIMARY KEY, name TEXT NOT NULL COLLATE NOCASE UNIQUE,
        capability TEXT NOT NULL, owner_id TEXT NOT NULL REFERENCES owners(id));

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

CREATE TABLE service_portfolio_links(
        service_id TEXT PRIMARY KEY REFERENCES services(id), application_id TEXT NOT NULL REFERENCES business_applications(id));

CREATE TABLE services(id TEXT PRIMARY KEY,name TEXT NOT NULL,owner_id TEXT NOT NULL REFERENCES owners(id),environment_id TEXT NOT NULL REFERENCES environments(id),criticality TEXT NOT NULL CHECK(criticality IN ('P1','P2','P3')),status TEXT NOT NULL,description TEXT NOT NULL);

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
