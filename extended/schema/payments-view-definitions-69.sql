-- Reference-only definitions, selected from 69-ontology-outbound.sql; no grants, credentials, or data.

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
