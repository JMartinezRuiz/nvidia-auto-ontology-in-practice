BEGIN;
SET LOCAL lock_timeout='5s';
ALTER TABLE router.messages ADD COLUMN IF NOT EXISTS document_key text;
UPDATE router.messages SET document_key='LEGACY-'||sequence WHERE document_key IS NULL;
ALTER TABLE router.messages ALTER COLUMN document_key SET NOT NULL;
ALTER TABLE router.messages DROP CONSTRAINT IF EXISTS messages_order_id_type_direction_key;
CREATE UNIQUE INDEX IF NOT EXISTS router_message_key ON router.messages(order_id,direction,document_key);
ALTER TABLE router.orders DROP CONSTRAINT IF EXISTS orders_phase_check;
ALTER TABLE router.orders ADD CHECK(phase IN ('validation','routing','risk','queue','network','settled','rejected','returned'));
CREATE TABLE IF NOT EXISTS router.intake_attempts (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, order_id text NOT NULL REFERENCES router.orders(id),
 at timestamptz NOT NULL, source text NOT NULL, outcome text NOT NULL CHECK(outcome IN ('RECEIVED','DUPLICATE'))
);
GRANT SELECT,INSERT ON router.intake_attempts TO hub_runtime;
CREATE INDEX IF NOT EXISTS router_intake_order ON router.intake_attempts(order_id,id);
CREATE TABLE IF NOT EXISTS router.message_versions (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 message_sequence bigint NOT NULL REFERENCES router.messages(sequence),
 version int NOT NULL CHECK(version>0),
 xml text NOT NULL, digest text NOT NULL CHECK(length(digest)=64), captured_at timestamptz,
 UNIQUE(message_sequence,version), UNIQUE(message_sequence,digest)
);
INSERT INTO router.message_versions(message_sequence,version,xml,digest)
SELECT sequence,1,xml,encode(sha256(convert_to(xml,'UTF8')),'hex') FROM router.messages
ON CONFLICT DO NOTHING;
CREATE TABLE IF NOT EXISTS router.message_links (
 source bigint NOT NULL REFERENCES router.message_versions(id),
 target bigint NOT NULL REFERENCES router.message_versions(id),
 relation text NOT NULL CHECK(relation IN ('TRANSFORMED_TO','RESPONSE_TO','RETURN_OF','FORWARDED_AS','REVISION_OF')),
 PRIMARY KEY(source,target,relation), CHECK(source<>target)
);
CREATE TABLE IF NOT EXISTS router.validation_results (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
 order_id text NOT NULL REFERENCES router.orders(id), message_version_id bigint NOT NULL REFERENCES router.message_versions(id),
 at timestamptz NOT NULL, valid boolean NOT NULL, profile text NOT NULL, checks jsonb NOT NULL
);
CREATE INDEX IF NOT EXISTS router_validation_order ON router.validation_results(order_id,id);
CREATE TABLE IF NOT EXISTS router.dedup_keys (
 source text NOT NULL, reference text NOT NULL, order_id text NOT NULL REFERENCES router.orders(id),
 first_seen timestamptz NOT NULL, PRIMARY KEY(source,reference)
);
INSERT INTO router.dedup_keys SELECT request->>'source',id,id,received_at FROM router.orders WHERE request ? 'source' ON CONFLICT DO NOTHING;
CREATE TABLE IF NOT EXISTS router.routing_rule_versions (
 rail text NOT NULL, direction text NOT NULL, version int NOT NULL, destination text NOT NULL,
 PRIMARY KEY(rail,direction,version), CHECK(direction IN ('IN','OUT'))
);
INSERT INTO router.routing_rule_versions (rail,direction,version,destination) VALUES
 ('swift','OUT',1,'SWFMOK'), ('fedwire','OUT',1,'FEDMOK'), ('fednow','OUT',1,'FEDMOK'),
 ('swift','IN',1,'CORPAY'), ('fedwire','IN',1,'CORPAY'), ('fednow','IN',1,'CORPAY')
ON CONFLICT DO NOTHING;
CREATE TABLE IF NOT EXISTS router.routing_decisions (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, order_id text NOT NULL REFERENCES router.orders(id),
 at timestamptz NOT NULL, rail text NOT NULL, direction text NOT NULL, version int,
 destination text, reason text NOT NULL,
 FOREIGN KEY(rail,direction,version) REFERENCES router.routing_rule_versions(rail,direction,version)
);
CREATE TABLE IF NOT EXISTS router.external_check_requests (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, order_id text NOT NULL REFERENCES router.orders(id),
 at timestamptz NOT NULL, service text NOT NULL, request_key text NOT NULL, payload jsonb NOT NULL
);
CREATE TABLE IF NOT EXISTS router.external_check_responses (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, request_id bigint NOT NULL REFERENCES router.external_check_requests(id),
 at timestamptz NOT NULL, status text NOT NULL
);
CREATE TABLE IF NOT EXISTS router.dispatch_attempts (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, order_id text NOT NULL REFERENCES router.orders(id),
 at timestamptz NOT NULL, rail text NOT NULL, dispatch_key text NOT NULL,
 message_version_id bigint REFERENCES router.message_versions(id), status text NOT NULL, UNIQUE(dispatch_key)
);
CREATE TABLE IF NOT EXISTS router.network_responses (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, order_id text NOT NULL REFERENCES router.orders(id),
 at timestamptz NOT NULL, dispatch_key text NOT NULL REFERENCES router.dispatch_attempts(dispatch_key),
 kind text NOT NULL CHECK(kind IN ('TRANSPORT','BUSINESS','INVESTIGATION')),
 status text NOT NULL, message_version_id bigint REFERENCES router.message_versions(id), observed_reference text, provider_payload jsonb
);
ALTER TABLE router.network_responses ADD COLUMN IF NOT EXISTS observed_reference text;
ALTER TABLE router.network_responses ADD COLUMN IF NOT EXISTS provider_payload jsonb;
CREATE TABLE IF NOT EXISTS router.exception_actions (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, case_id bigint NOT NULL REFERENCES router.exception_cases(id),
 at timestamptz NOT NULL, actor text NOT NULL, action text NOT NULL, reason text NOT NULL
);
CREATE TABLE IF NOT EXISTS router.exception_approvals (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, action_id bigint NOT NULL REFERENCES router.exception_actions(id),
 at timestamptz NOT NULL, actor text NOT NULL, decision text NOT NULL, reason text NOT NULL,
 CHECK(decision IN ('APPROVE','REJECT')), UNIQUE(action_id)
);
CREATE INDEX IF NOT EXISTS router_route_order ON router.routing_decisions(order_id,id);
CREATE INDEX IF NOT EXISTS router_external_order ON router.external_check_requests(order_id,id);
CREATE INDEX IF NOT EXISTS router_network_order ON router.network_responses(order_id,id);
GRANT SELECT,INSERT ON router.message_versions,router.message_links,router.validation_results,router.dedup_keys,
 router.routing_decisions,router.external_check_requests,router.external_check_responses,router.dispatch_attempts,
 router.network_responses,router.exception_actions,router.exception_approvals TO hub_runtime;
GRANT UPDATE(status) ON router.dispatch_attempts TO hub_runtime;
GRANT SELECT ON router.routing_rule_versions TO hub_runtime;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA router TO hub_runtime;
CREATE OR REPLACE FUNCTION router.job_name(step text,item jsonb) RETURNS text LANGUAGE sql IMMUTABLE AS $$
 SELECT CASE step
   WHEN 'validate' THEN CASE WHEN item->>'direction'='IN' THEN upper(item->>'rail')||'_RECEIVE' ELSE 'INTERNAL_RECEIVE' END
   WHEN 'risk' THEN 'FRAUD_CHECK'
   WHEN 'route' THEN 'ROUTING'
   WHEN 'eligible' THEN 'ELIGIBILITY'
   WHEN 'dispatch' THEN upper(item->>'rail')||'_PREPARE'
   WHEN 'commit_dispatch' THEN upper(item->>'rail')||'_SEND'
   WHEN 'uncertain' THEN 'CHECK_DISPATCH'
   WHEN 'await_confirmation' THEN upper(item->>'rail')||'_CONFIRMATION'
   WHEN 'await_return' THEN upper(item->>'rail')||'_RETURN'
   ELSE upper(step)
 END
$$;
ALTER TABLE router.exception_cases DROP CONSTRAINT IF EXISTS exception_cases_queue_code_check;
ALTER TABLE router.exception_cases ADD CHECK(queue_code IN ('PC','NC','PE','DQ','RISK','ACK','NET_REJECT','RETURN','TR','NW'));
CREATE OR REPLACE FUNCTION router.classify_exception(step text,phase text,item jsonb) RETURNS text LANGUAGE sql IMMUTABLE AS $$
 SELECT CASE
   WHEN item->>'hold_code' IN ('TR','NW') THEN item->>'hold_code'
   WHEN item->>'transport_state'='NO_ACK' THEN 'ACK'
   WHEN phase='risk' AND item->>'order_state'='ON_HOLD' THEN 'RISK'
   WHEN phase='queue' AND item ? 'hold_control' THEN 'PE'
   WHEN phase='queue' AND item->>'jornada_state'='CUTOFF' THEN 'NC'
   WHEN phase='queue' AND item->>'jornada_state' IN ('EOD','BEFORE_OPEN') THEN 'PC'
   WHEN phase='network' AND step IN ('dispatch','commit_dispatch') THEN 'DQ'
   WHEN phase='rejected' AND item->>'network_state'='RJCT' THEN 'NET_REJECT'
   WHEN phase='returned' THEN 'RETURN'
 END
$$;
COMMIT;
