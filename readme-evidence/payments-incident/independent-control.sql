\set ON_ERROR_STOP on
BEGIN READ ONLY;
WITH window_evidence AS (
 SELECT d.order_id,d.dispatch_key,min(n.at) no_ack_at
 FROM router.dispatch_attempts d JOIN router.network_responses n ON n.order_id=d.order_id AND n.dispatch_key=d.dispatch_key
 WHERE d.rail='swift' AND n.kind='TRANSPORT' AND n.status='NO_ACK'
 AND n.at>=TIMESTAMP '2026-11-30 09:05:00' AT TIME ZONE 'America/New_York'
 AND n.at<TIMESTAMP '2026-11-30 09:25:00' AT TIME ZONE 'America/New_York'
 GROUP BY 1,2
), matched AS (
 SELECT w.*, EXISTS (SELECT 1 FROM router.network_responses s WHERE s.dispatch_key=w.dispatch_key
 AND s.order_id=w.order_id AND s.kind='BUSINESS' AND s.status='SETTLEMENT_REPORTED' AND s.at>w.no_ack_at)
 AND NOT EXISTS (SELECT 1 FROM router.network_responses a WHERE a.dispatch_key=w.dispatch_key
 AND a.order_id=w.order_id AND a.kind='TRANSPORT' AND a.status='ACK') AS recovered
 FROM window_evidence w
), order_mark AS (
 SELECT order_id,bool_or(recovered) recovered FROM matched GROUP BY order_id
), grain AS (
 SELECT o.item->>'currency' currency,m.*,
  (SELECT count(DISTINCT d.dispatch_key) FROM router.dispatch_attempts d WHERE d.order_id=m.order_id AND d.rail='swift') n_dispatches,
  (SELECT count(DISTINCT i.id) FROM router.intake_attempts i WHERE i.order_id=m.order_id AND i.outcome='DUPLICATE') n_duplicates
 FROM order_mark m JOIN router.orders o ON o.id=m.order_id
)
SELECT currency,count(*) affected_orders,sum(n_dispatches) swift_dispatches,count(*) FILTER(WHERE recovered) settled_without_ack,
 sum(n_duplicates) suppressed_duplicates FROM grain GROUP BY 1 ORDER BY 1;
ROLLBACK;
