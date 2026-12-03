BEGIN READ ONLY;
SET LOCAL ROLE ontology_payments_month_reader;
WITH dated AS (
 SELECT p.order_id,p.rail,p.direction,
        (i.captured_at AT TIME ZONE 'America/New_York')::date AS activity_date
 FROM ontology_payments_month.payment_orders p
 JOIN ontology_payments_month.received_original_payment_messages i
   ON p.order_id=i.order_id AND p.rail=i.received_rail
 WHERE p.direction='IN' AND p.rail IN ('swift','fedwire')
 UNION ALL
 SELECT p.order_id,p.rail,p.direction,d.first_dispatch_date_et
 FROM ontology_payments_month.payment_orders p
 JOIN ontology_payments_month.dispatched_original_payment_messages d
   ON p.order_id=d.order_id AND p.rail=d.dispatched_rail
 WHERE p.direction='OUT' AND p.rail IN ('swift','fedwire')
)
SELECT to_char(activity_date,'YYYY-MM') AS month,rail,
       count(DISTINCT order_id) FILTER (WHERE direction='IN') AS received,
       count(DISTINCT order_id) FILTER (WHERE direction='OUT') AS sent,
       count(DISTINCT order_id) AS total
FROM dated
WHERE activity_date BETWEEN DATE '2026-10-19' AND DATE '2026-12-02'
GROUP BY 1,2 ORDER BY 1,2;
ROLLBACK;
