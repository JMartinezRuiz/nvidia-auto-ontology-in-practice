-- Reference-only definitions, selected from 65-month-ontology.sql; no grants, credentials, or data.

CREATE VIEW ontology_payments_month.payment_orders AS
SELECT id AS order_id, irn AS control_number, received_at,
 (received_at AT TIME ZONE 'America/New_York')::date AS received_date_et,
 item->>'direction' AS direction, item->>'rail' AS rail, item->>'currency' AS currency,
 (item->>'amount_cents')::bigint AS principal_minor_units, item->>'order_state' AS current_router_state
FROM router.orders;

CREATE VIEW ontology_payments_month.participants AS
SELECT participant_id,legal_name,country,participant_kind FROM router.participants;

CREATE VIEW ontology_payments_month.participant_identifiers AS
SELECT identifier_id,participant_id,rail,scheme,member_id,branch_id,valid_from,valid_until
FROM router.participant_identifiers;

CREATE VIEW ontology_payments_month.received_original_payment_messages AS
SELECT DISTINCT ON (o.id) o.id AS order_id,v.id AS message_version_id,m.type AS message_type,i.interface AS received_rail,
 i.captured_at AS captured_at,m.document_key AS network_reference
FROM router.receive_messages i JOIN router.messages m ON m.sequence=i.message_sequence
JOIN router.orders o ON o.id=i.order_id JOIN router.message_versions v ON v.message_sequence=m.sequence AND v.version=1
WHERE o.item->>'direction'='IN' AND i.interface IN ('fedwire','fednow','swift') AND m.direction='IN' AND m.type ~ '^pacs[.](008|009)([.]|$)'
ORDER BY o.id,i.captured_at NULLS LAST,i.message_sequence;

CREATE VIEW ontology_payments_month.message_participants AS
SELECT message_version_id,role,transaction_index,rail,scheme,member_id,identifier_id,source_path,observed_at
FROM router.message_participants;

CREATE VIEW ontology_payments_month.intake_attempts AS
SELECT id AS attempt_id,order_id,at AS attempted_at,source,outcome FROM router.intake_attempts;

CREATE VIEW ontology_payments_month.daily_closings AS
SELECT business_date,report_at,bank_cutoff_checkpoint,calendar_label FROM router.replay_day;

CREATE VIEW ontology_payments_month.order_closing_snapshots AS
SELECT business_date,order_id,cohort,close_state,phase,order_state,network_state,transport_state,risk_state
FROM router.replay_day_orders;

CREATE VIEW ontology_payments_month.network_dispatches AS
SELECT order_id,dispatch_key,rail,at AS dispatch_recorded_at,status FROM router.dispatch_attempts;

CREATE VIEW ontology_payments_month.network_responses AS
SELECT id AS network_response_id,order_id,dispatch_key,at AS response_at,kind,status FROM router.network_responses;

CREATE VIEW ontology_payments_month.payment_returns AS
SELECT id AS return_id,order_id,dispatch_key,message_id,received_at,currency,amount_cents AS returned_minor_units,reason_code
FROM router.payment_returns;

CREATE VIEW ontology_payments_month.core_postings AS
SELECT * FROM router.month_core_postings;

CREATE VIEW ontology_payments_month.statement_entries AS
SELECT * FROM router.month_statement_entries;

CREATE VIEW ontology_payments_month.statement_order_links AS
SELECT * FROM router.month_statement_links;

CREATE VIEW ontology_payments_month.reconciliation_matches AS
SELECT * FROM router.month_reconciliation_matches;
