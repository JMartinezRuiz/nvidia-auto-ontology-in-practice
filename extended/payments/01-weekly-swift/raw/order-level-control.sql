BEGIN READ ONLY;
SET LOCAL statement_timeout='25s';
WITH in_all AS (
 SELECT o.id order_id,o.irn control_number,i.captured_at event_at,o.received_at order_intake_at,i.interface rail,
        m.type message_type,v.id message_version_id,null::text dispatch_key,'received' direction,
        row_number() OVER(PARTITION BY o.id,i.interface ORDER BY i.captured_at NULLS LAST,i.message_sequence,v.id) rn
 FROM router.receive_messages i JOIN router.orders o ON o.id=i.order_id
 JOIN router.messages m ON m.sequence=i.message_sequence AND m.order_id=o.id
 JOIN router.message_versions v ON v.message_sequence=m.sequence AND v.version=1
 WHERE i.interface='swift' AND o.item->>'rail'=i.interface AND o.item->>'direction'='IN'
   AND m.direction='IN' AND m.type ~ '^pacs[.](008|009)([.]|$)'
), out_all AS (
 SELECT o.id order_id,o.irn control_number,d.at event_at,o.received_at order_intake_at,d.rail,
        m.type message_type,v.id message_version_id,d.dispatch_key,'sent' direction,
        row_number() OVER(PARTITION BY o.id,d.rail ORDER BY d.at,d.id) rn
 FROM router.dispatch_attempts d JOIN router.orders o ON o.id=d.order_id
 JOIN router.message_versions v ON v.id=d.message_version_id
 JOIN router.messages m ON m.sequence=v.message_sequence AND m.order_id=o.id
 WHERE d.rail='swift' AND o.item->>'rail'=d.rail AND o.item->>'direction'='OUT'
   AND m.direction='OUT' AND m.type ~ '^pacs[.](008|009)([.]|$)'
), dated AS (
 SELECT *, (event_at AT TIME ZONE 'America/New_York')::date activity_date_et,
 (order_intake_at AT TIME ZONE 'America/New_York')::date intake_date_et
 FROM (SELECT * FROM in_all WHERE rn=1 UNION ALL SELECT * FROM out_all WHERE rn=1) all_first
)
SELECT order_id,control_number,rail,direction,message_type,split_part(message_type,'.',1)||'.'||split_part(message_type,'.',2) AS family,
 event_at,order_intake_at,activity_date_et,intake_date_et,message_version_id,dispatch_key
FROM dated
WHERE activity_date_et BETWEEN DATE '2026-11-23' AND DATE '2026-11-29'
 OR (direction='received' AND intake_date_et BETWEEN DATE '2026-11-23' AND DATE '2026-11-29')
ORDER BY direction,activity_date_et,event_at,order_id;
ROLLBACK;
