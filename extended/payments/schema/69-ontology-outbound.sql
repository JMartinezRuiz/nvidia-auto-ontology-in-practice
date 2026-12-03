\set ON_ERROR_STOP on
BEGIN;
DO $$ BEGIN
 IF current_database() <> 'payments_lab_replay_20261202_extended' THEN
  RAISE EXCEPTION 'Apply only to the extended synthetic replay';
 END IF;
END $$;
CREATE OR REPLACE VIEW ontology_payments_month.dispatched_original_payment_messages AS
SELECT DISTINCT ON (d.order_id,d.rail)
 d.order_id,d.rail AS dispatched_rail,d.at AS first_dispatch_at,
 (d.at AT TIME ZONE 'America/New_York')::date AS first_dispatch_date_et,
 m.type AS message_type,d.message_version_id,d.dispatch_key
FROM router.dispatch_attempts d
JOIN router.orders o ON o.id=d.order_id AND o.item->>'direction'='OUT'
JOIN router.message_versions v ON v.id=d.message_version_id
JOIN router.messages m ON m.sequence=v.message_sequence AND m.order_id=d.order_id
WHERE m.direction='OUT' AND m.type ~ '^pacs[.](008|009)([.]|$)'
ORDER BY d.order_id,d.rail,d.at,d.id;
COMMENT ON VIEW ontology_payments_month.dispatched_original_payment_messages IS
 'OUT only, first recorded actual outbound value dispatch per order and rail, with ISO 20022 type from the network-dispatched message version. Excludes later attempts, acknowledgments and returns. For daily IN and OUT reports, UNION ALL with received_original_payment_messages (IN only); join payment_orders to each branch on order_id. Do not use an inbound message view to classify an outbound order. Actual dispatch is not proof of settlement.';
COMMENT ON COLUMN ontology_payments_month.dispatched_original_payment_messages.first_dispatch_date_et IS 'Calendar date in America/New_York of first actual dispatch; use for grouping outbound activity by day, not order intake date.';
COMMENT ON COLUMN ontology_payments_month.dispatched_original_payment_messages.message_type IS 'Full message type including version, normally pacs.008.001.08 or pacs.009.001.08; this is the type sent, not a return or ACK.';
REVOKE ALL ON ontology_payments_month.dispatched_original_payment_messages FROM PUBLIC;
GRANT SELECT ON ontology_payments_month.dispatched_original_payment_messages TO ontology_payments_month_reader;
COMMIT;
