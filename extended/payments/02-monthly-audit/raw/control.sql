BEGIN READ ONLY;
WITH raw_receipts AS (
  SELECT o.id, i.interface AS rail, min(i.captured_at) AS at
  FROM router.orders o
  JOIN router.receive_messages i ON i.order_id=o.id
  JOIN router.messages m ON m.sequence=i.message_sequence
  JOIN router.message_versions v ON v.message_sequence=m.sequence AND v.version=1
  WHERE o.item->>'direction'='IN' AND o.item->>'rail'=i.interface
    AND i.interface IN ('swift','fedwire') AND m.direction='IN'
    AND split_part(m.type,'.',1)='pacs' AND split_part(m.type,'.',2) IN ('008','009')
  GROUP BY o.id,i.interface
), raw_dispatches AS (
  SELECT o.id, d.rail, min(d.at) AS at
  FROM router.orders o
  JOIN router.dispatch_attempts d ON d.order_id=o.id
  JOIN router.message_versions v ON v.id=d.message_version_id
  JOIN router.messages m ON m.sequence=v.message_sequence AND m.order_id=o.id
  WHERE o.item->>'direction'='OUT' AND o.item->>'rail'=d.rail
    AND d.rail IN ('swift','fedwire') AND m.direction='OUT'
    AND split_part(m.type,'.',1)='pacs' AND split_part(m.type,'.',2) IN ('008','009')
  GROUP BY o.id,d.rail
), dated AS (
  SELECT id,rail,'IN' AS direction,(at AT TIME ZONE 'America/New_York')::date AS activity_date FROM raw_receipts
  UNION ALL
  SELECT id,rail,'OUT',(at AT TIME ZONE 'America/New_York')::date FROM raw_dispatches
)
SELECT to_char(activity_date,'YYYY-MM') AS month,rail,
       count(*) FILTER (WHERE direction='IN') AS received,
       count(*) FILTER (WHERE direction='OUT') AS sent,
       count(*) AS total
FROM dated
WHERE activity_date BETWEEN DATE '2026-10-19' AND DATE '2026-12-02'
GROUP BY 1,2 ORDER BY 1,2;
ROLLBACK;
