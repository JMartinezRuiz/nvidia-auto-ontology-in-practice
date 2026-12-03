BEGIN READ ONLY;
SET LOCAL statement_timeout='25s';
WITH scoped_returns AS (
 SELECT o.irn icn,o.id order_id,d.rail,r.currency,(o.item->>'amount_cents')::bigint principal_minor_units,
  d.dispatch_key,d.at dispatch_at,f.at first_business_at,f.status first_business_status,
  r.id return_id,r.message_id,r.message_version_id,r.received_at return_receipt_at,
  r.reason_code,r.amount_cents returned_minor_units,
  min(d.at) OVER(PARTITION BY r.order_id,r.currency) earliest_qualifying_dispatch_at
 FROM router.payment_returns r JOIN router.orders o ON o.id=r.order_id AND o.item->>'currency'=r.currency
 JOIN router.dispatch_attempts d ON d.dispatch_key=r.dispatch_key AND d.order_id=r.order_id
 CROSS JOIN LATERAL (
  SELECT n.at,n.status FROM router.network_responses n
  WHERE n.dispatch_key=d.dispatch_key AND n.order_id=d.order_id AND n.kind='BUSINESS'
  ORDER BY n.at,n.id LIMIT 1
 ) f
 WHERE f.status='SETTLEMENT_REPORTED' AND r.received_at>f.at
   AND (r.received_at AT TIME ZONE 'America/New_York')::date >= DATE '2026-11-01'
   AND (r.received_at AT TIME ZONE 'America/New_York')::date < DATE '2026-12-01'
), audited AS (
 SELECT q.*,
   ARRAY(SELECT c.business_date::text
     FROM router.replay_day_orders s JOIN router.replay_day c USING (business_date)
     WHERE s.order_id=q.order_id AND s.close_state='OPEN' AND c.report_at<q.earliest_qualifying_dispatch_at
     ORDER BY c.business_date) AS prior_open_business_dates,
   ARRAY(SELECT c.report_at::text
     FROM router.replay_day_orders s JOIN router.replay_day c USING (business_date)
     WHERE s.order_id=q.order_id AND s.close_state='OPEN' AND c.report_at<q.earliest_qualifying_dispatch_at
     ORDER BY c.business_date) AS prior_open_report_instants,
   sum(returned_minor_units) OVER (PARTITION BY order_id,currency) total_returned_minor_units
 FROM scoped_returns q
)
SELECT * FROM audited WHERE cardinality(prior_open_business_dates)>0
  AND total_returned_minor_units>0 AND total_returned_minor_units<principal_minor_units
ORDER BY icn,return_receipt_at,return_id;
ROLLBACK;
