\set ON_ERROR_STOP on
BEGIN;
DO $$ BEGIN IF current_database()<>'payments_lab_replay_20261128' THEN RAISE EXCEPTION 'QA historical replay only'; END IF; END $$;
CREATE ROLE ontology_payments_qa_reader LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOINHERIT;
ALTER ROLE ontology_payments_qa_reader SET default_transaction_read_only = on;
ALTER ROLE ontology_payments_qa_reader SET statement_timeout = '15s';
ALTER ROLE ontology_payments_qa_reader SET search_path = 'ontology_payments_qa', 'pg_catalog';
CREATE SCHEMA ontology_payments_qa;
REVOKE ALL ON SCHEMA ontology_payments_qa FROM PUBLIC;
CREATE VIEW ontology_payments_qa.payment_orders AS
SELECT id AS order_id, irn AS icn, received_at,
       (received_at AT TIME ZONE 'America/New_York')::date AS received_date_et,
       request->>'source' AS source, item->>'direction' AS direction, item->>'rail' AS rail,
       item->>'destination' AS destination, item->>'currency' AS currency,
       (item->>'amount_cents')::bigint AS principal_minor_units, phase, item->>'order_state' AS order_state,
       item->>'risk_state' AS risk_state, item->>'transport_state' AS transport_state,
       item->>'network_state' AS network_state
FROM router.orders;
CREATE VIEW ontology_payments_qa.daily_closings AS
SELECT business_date, calendar_label, opened_at, bank_cutoff_checkpoint, report_at,
       (summary->>'new')::int AS new_orders, (summary->>'carry_in')::int AS carry_in_orders,
       (summary#>>'{totals,COMPLETED}')::int AS completed_orders,
       (summary#>>'{totals,RETURNED}')::int AS returned_orders,
       (summary#>>'{totals,REJECTED}')::int AS rejected_orders,
       (summary#>>'{totals,OPEN}')::int AS open_orders
FROM router.replay_day;
CREATE VIEW ontology_payments_qa.intake_attempts AS
SELECT id AS attempt_id, order_id, at AS attempted_at,
       (at AT TIME ZONE 'America/New_York')::date AS attempt_date_et, source, outcome
FROM router.intake_attempts;
CREATE VIEW ontology_payments_qa.network_dispatches AS
SELECT d.dispatch_key, d.order_id, d.rail, d.at AS dispatched_at, d.status AS dispatch_status,
       ack.at AS technical_ack_at, biz.at AS first_business_response_at, biz.status AS first_business_status,
       CASE WHEN biz.at >= d.at THEN extract(epoch FROM (biz.at-d.at)) END AS first_business_response_seconds
FROM router.dispatch_attempts d
LEFT JOIN LATERAL (
 SELECT n.at FROM router.network_responses n WHERE n.dispatch_key=d.dispatch_key
 AND n.kind='TRANSPORT' AND n.status='ACK' ORDER BY n.at,n.id LIMIT 1
) ack ON true
LEFT JOIN LATERAL (
 SELECT n.at,n.status FROM router.network_responses n WHERE n.dispatch_key=d.dispatch_key
 AND n.kind='BUSINESS' ORDER BY n.at,n.id LIMIT 1
) biz ON true;
CREATE VIEW ontology_payments_qa.payment_returns AS
SELECT id AS return_id, order_id, dispatch_key, received_at, currency, amount_cents AS returned_minor_units, reason_code
FROM router.payment_returns;
CREATE VIEW ontology_payments_qa.order_closing_snapshots AS
SELECT business_date, order_id, cohort, close_state, phase, order_state, network_state, transport_state, risk_state, next_at
FROM router.replay_day_orders;
COMMENT ON SCHEMA ontology_payments_qa IS 'Synthetic PaymentsLab replay only, from 24 to 30 Nov 2026, in New York local reporting dates.';
COMMENT ON VIEW ontology_payments_qa.payment_orders IS 'One row per distinct payment order. Minor units are currency-specific. Internal ACK means hand-off; not settlement.';
COMMENT ON VIEW ontology_payments_qa.daily_closings IS 'One row per report date. New plus carry-in equals completed plus returned plus rejected plus open. Do not sum daily status totals as distinct orders.';
COMMENT ON VIEW ontology_payments_qa.intake_attempts IS 'One row per source transmission attempt. DUPLICATE is a suppressed retry linked to the existing order; it is not a second payment.';
COMMENT ON VIEW ontology_payments_qa.network_dispatches IS 'One row per external dispatch with first business response and technical ACK as independent observations. Technical ACK is not settlement.';
COMMENT ON VIEW ontology_payments_qa.payment_returns IS 'One row per validated return document. Multiple partial returns can refer to a single payment.';
COMMENT ON VIEW ontology_payments_qa.order_closing_snapshots IS 'One row per business date and order included in that closing snapshot; an order may appear on multiple dates.';
GRANT CONNECT ON DATABASE payments_lab_replay_20261128 TO ontology_payments_qa_reader;
GRANT USAGE ON SCHEMA ontology_payments_qa TO ontology_payments_qa_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA ontology_payments_qa TO ontology_payments_qa_reader;
COMMIT;
