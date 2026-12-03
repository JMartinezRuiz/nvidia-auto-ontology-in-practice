BEGIN READ ONLY;
SELECT o.item->>'rail' AS rail,c.close_state,count(*) AS orders,
  sum((d.nd>0)::int) AS dispatched_orders,
  sum((d.na>0)::int) AS acknowledged_orders,
  sum((d.nb>0)::int) AS business_response_orders
FROM router.replay_day_orders c
JOIN router.orders o ON o.id=c.order_id
JOIN router.replay_day x ON x.business_date=c.business_date
CROSS JOIN LATERAL (
 SELECT count(*) nd,
   count(*) FILTER (WHERE EXISTS (SELECT 1 FROM router.network_responses a
     WHERE a.dispatch_key=t.dispatch_key AND a.kind='TRANSPORT' AND a.status='ACK' AND a.at<=x.report_at)) na,
   count(*) FILTER (WHERE EXISTS (SELECT 1 FROM router.network_responses b
     WHERE b.dispatch_key=t.dispatch_key AND b.kind='BUSINESS' AND b.at<=x.report_at)) nb
 FROM router.dispatch_attempts t WHERE t.order_id=o.id AND t.rail=o.item->>'rail' AND t.at<=x.report_at
) d
WHERE c.business_date='2026-11-30' AND c.cohort='CARRY_IN'
AND EXISTS (SELECT 1 FROM router.replay_day_orders p WHERE p.order_id=o.id AND p.business_date='2026-11-29' AND p.close_state='OPEN')
GROUP BY 1,2 ORDER BY 1,2;
SELECT o.irn icn, o.item->>'rail' rail,r.currency,c.open_closings,q.return_documents,q.returned_minor_units,(o.item->>'amount_cents')::bigint principal_minor_units
FROM router.orders o
CROSS JOIN LATERAL (SELECT o.item->>'currency' AS currency) r
CROSS JOIN LATERAL (
 SELECT count(*) return_documents,sum(p.amount_cents) returned_minor_units,min(t.at) first_dispatch
 FROM router.payment_returns p
 JOIN router.dispatch_attempts t ON t.order_id=p.order_id AND t.dispatch_key=p.dispatch_key
 CROSS JOIN LATERAL (
  SELECT b.at,b.status FROM router.network_responses b WHERE b.dispatch_key=t.dispatch_key AND b.kind='BUSINESS' ORDER BY b.at,b.id LIMIT 1
 ) first_business
 WHERE p.order_id=o.id AND p.currency=r.currency AND first_business.status='SETTLEMENT_REPORTED' AND p.received_at>first_business.at
) q
CROSS JOIN LATERAL (
 SELECT count(DISTINCT h.business_date) open_closings FROM router.replay_day h
 WHERE h.report_at<q.first_dispatch AND EXISTS (
 SELECT 1 FROM router.replay_day_orders s WHERE s.business_date=h.business_date AND s.order_id=o.id AND s.close_state='OPEN'
 )
) c
WHERE q.return_documents>0 AND c.open_closings>0
ORDER BY 1;
ROLLBACK;
