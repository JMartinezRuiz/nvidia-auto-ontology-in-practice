-- Apply as database owner after 61, 62 and 64. No login is created here.
BEGIN;
DO $$ BEGIN
 IF current_database() NOT LIKE 'payments_lab_replay_%' THEN
   RAISE EXCEPTION 'Analytics migration is restricted to isolated replay databases';
 END IF;
END $$;
CREATE SCHEMA ontology_payments_month;
REVOKE ALL ON SCHEMA ontology_payments_month FROM PUBLIC;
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
COMMENT ON SCHEMA ontology_payments_month IS 'Isolated synthetic monthly replay. Reporting calendar America/New_York; timestamps are instants. Do not equate a router phase or technical ACK with settlement or customer posting.';
COMMENT ON VIEW ontology_payments_month.payment_orders IS 'One row per order. Current state, NOT as of any historical close; use snapshots or dated evidence for as-of.';
COMMENT ON VIEW ontology_payments_month.received_original_payment_messages IS 'One original network receipt per inbound value order. Join message_participants on message_version_id. Follow-up status, return and forwarded messages excluded.';
COMMENT ON VIEW ontology_payments_month.message_participants IS 'One identified role on an exact message version. For direct sender use INSTRUCTING_AGENT; DEBTOR_AGENT is the originator bank for customer transfers, DEBTOR_INSTITUTION for FI transfers; either can differ from the immediate sender. Join participant_identifiers then participants; do not use an adapter code as bank identity.';
COMMENT ON VIEW ontology_payments_month.intake_attempts IS 'One row per transmission attempt, including duplicate attempts. Count distinct orders separately from DUPLICATE attempts; aggregate before joining to one-to-many tables.';
COMMENT ON VIEW ontology_payments_month.order_closing_snapshots IS 'One row per order per daily router report. Use daily_closings.report_at for close timestamps. Router close_state is not external settlement or customer posting.';
COMMENT ON VIEW ontology_payments_month.payment_returns IS 'One row per validated return document, including partial returns. Group by order and currency before joining any per-order metrics. Never sum amounts across currencies.';
COMMENT ON VIEW ontology_payments_month.core_postings IS 'One mock core posting per movement. For customer credited use IN / PRINCIPAL and compare observed_at with closing report time. RETURN is a different movement. posted_at is effective time; observed_at is when evidence was available.';
COMMENT ON VIEW ontology_payments_month.statement_entries IS 'Independent synthetic external statement lines. settled_at is effective settlement, observed_at is availability. Never infer settlement from a technical ACK. Statement entries can have no router link or no core posting.';
COMMENT ON VIEW ontology_payments_month.statement_order_links IS 'External statement reference resolved to an order; join via statement_entry_id. An unlinked entry remains external evidence and is NOT an extra order.';
COMMENT ON VIEW ontology_payments_month.reconciliation_matches IS 'Pairs by reference, rail, currency, direction, movement; a matching reference can still have AMOUNT_MISMATCH. Compare matched_at to daily_closings.report_at for as-of reconciliation.';
REVOKE ALL ON ALL TABLES IN SCHEMA ontology_payments_month FROM PUBLIC;
COMMIT;
