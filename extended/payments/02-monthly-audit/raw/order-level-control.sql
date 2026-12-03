BEGIN READ ONLY;
SET LOCAL statement_timeout='25s';
WITH inbound AS (
 SELECT DISTINCT ON (o.id,i.interface) o.id order_id,o.irn control_number,i.interface rail,
   'received' direction,i.captured_at event_at,o.received_at order_intake_at,m.type message_type,
   v.id message_version_id,null::text dispatch_key
 FROM router.receive_messages i JOIN router.orders o ON o.id=i.order_id
 JOIN router.messages m ON m.sequence=i.message_sequence AND m.order_id=o.id
 JOIN router.message_versions v ON v.message_sequence=m.sequence AND v.version=1
 WHERE i.interface IN ('swift','fedwire') AND o.item->>'rail'=i.interface AND o.item->>'direction'='IN'
  AND m.direction='IN' AND m.type ~ '^pacs[.](008|009)([.]|$)'
 ORDER BY o.id,i.interface,i.captured_at NULLS LAST,i.message_sequence,v.id
), outbound AS (
 SELECT DISTINCT ON (o.id,d.rail) o.id order_id,o.irn control_number,d.rail,
   'sent' direction,d.at event_at,o.received_at order_intake_at,m.type message_type,
   v.id message_version_id,d.dispatch_key
 FROM router.dispatch_attempts d JOIN router.orders o ON o.id=d.order_id
 JOIN router.message_versions v ON v.id=d.message_version_id
 JOIN router.messages m ON m.sequence=v.message_sequence AND m.order_id=o.id
 WHERE d.rail IN ('swift','fedwire') AND o.item->>'rail'=d.rail AND o.item->>'direction'='OUT'
  AND m.direction='OUT' AND m.type ~ '^pacs[.](008|009)([.]|$)'
 ORDER BY o.id,d.rail,d.at,d.id
), dated AS (
 SELECT *, (event_at AT TIME ZONE 'America/New_York')::date activity_date_et,
 (order_intake_at AT TIME ZONE 'America/New_York')::date intake_date_et
 FROM (SELECT * FROM inbound UNION ALL SELECT * FROM outbound) source_events
)
SELECT * FROM dated
WHERE activity_date_et BETWEEN DATE '2026-10-19' AND DATE '2026-12-02'
ORDER BY activity_date_et,rail,direction,event_at,order_id;
ROLLBACK;
