WITH months AS (
  SELECT generate_series(DATE '2026-10-01', DATE '2026-12-01', INTERVAL '1 month')::date AS month_start
),
rails (rail) AS (
  VALUES ('swift'::text), ('fedwire'::text)
),
received_order_dates AS (
  SELECT order_id, received_rail AS rail, MIN(captured_at) AS event_at
  FROM ontology_payments_month.received_original_payment_messages
  WHERE received_rail IN ('swift', 'fedwire')
  GROUP BY order_id, received_rail
),
received AS (
  SELECT TO_CHAR((event_at AT TIME ZONE 'America/New_York')::date, 'YYYY-MM') AS month,
         rail,
         COUNT(DISTINCT order_id) AS received
  FROM received_order_dates
  WHERE (event_at AT TIME ZONE 'America/New_York')::date BETWEEN DATE '2026-10-19' AND DATE '2026-12-02'
  GROUP BY TO_CHAR((event_at AT TIME ZONE 'America/New_York')::date, 'YYYY-MM'), rail
),
sent_order_dates AS (
  SELECT order_id, dispatched_rail AS rail, MIN(first_dispatch_at) AS event_at
  FROM ontology_payments_month.dispatched_original_payment_messages
  WHERE dispatched_rail IN ('swift', 'fedwire')
  GROUP BY order_id, dispatched_rail
),
sent AS (
  SELECT TO_CHAR((event_at AT TIME ZONE 'America/New_York')::date, 'YYYY-MM') AS month,
         rail,
         COUNT(DISTINCT order_id) AS sent
  FROM sent_order_dates
  WHERE (event_at AT TIME ZONE 'America/New_York')::date BETWEEN DATE '2026-10-19' AND DATE '2026-12-02'
  GROUP BY TO_CHAR((event_at AT TIME ZONE 'America/New_York')::date, 'YYYY-MM'), rail
)
SELECT TO_CHAR(m.month_start, 'YYYY-MM') AS month,
       rails.rail,
       COALESCE(r.received, 0) AS received,
       COALESCE(s.sent, 0) AS sent,
       COALESCE(r.received, 0) + COALESCE(s.sent, 0) AS total
FROM months m
CROSS JOIN rails
LEFT JOIN received r
  ON r.month = TO_CHAR(m.month_start, 'YYYY-MM')
 AND r.rail = rails.rail
LEFT JOIN sent s
  ON s.month = TO_CHAR(m.month_start, 'YYYY-MM')
 AND s.rail = rails.rail
ORDER BY m.month_start, rails.rail;
