WITH qualified AS (
 SELECT r.order_id,r.currency,count(*) return_documents,sum(r.returned_minor_units) returned_minor_units,min(d.dispatched_at) first_dispatch
 FROM payment_returns r
 JOIN network_dispatches d ON r.order_id=d.order_id AND r.dispatch_key=d.dispatch_key
 WHERE d.first_business_status='SETTLEMENT_REPORTED' AND r.received_at>d.first_business_response_at
 GROUP BY r.order_id,r.currency
), open_counts AS (
 SELECT q.order_id,q.currency,count(DISTINCT s.business_date) open_closings
 FROM qualified q JOIN order_closing_snapshots s USING(order_id)
 JOIN daily_closings x USING(business_date)
 WHERE s.close_state='OPEN' AND x.report_at<q.first_dispatch GROUP BY 1,2
)
SELECT o.icn,o.rail,q.currency,c.open_closings,q.return_documents,q.returned_minor_units,o.principal_minor_units
FROM qualified q JOIN open_counts c USING(order_id,currency)
JOIN payment_orders o USING(order_id,currency)
ORDER BY o.icn;
