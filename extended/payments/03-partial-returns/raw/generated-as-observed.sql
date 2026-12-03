WITH qualifying_returns AS (
    SELECT r.return_id, r.order_id, r.currency, r.returned_minor_units, d.dispatched_at
    FROM ontology_payments_qa.payment_returns AS r
    JOIN ontology_payments_qa.network_dispatches AS d
      ON d.dispatch_key = r.dispatch_key
     AND d.order_id = r.order_id
    JOIN ontology_payments_qa.payment_orders AS o
      ON o.order_id = r.order_id
     AND o.currency = r.currency
    WHERE r.received_at >= TIMESTAMPTZ '2026-11-01 00:00:00+00'
      AND r.received_at < TIMESTAMPTZ '2026-12-01 00:00:00+00'
      AND d.first_business_status = 'SETTLEMENT_REPORTED'
      AND r.received_at > d.first_business_response_at
), return_summary AS (
    SELECT order_id, currency,
           COUNT(DISTINCT return_id) AS return_documents,
           SUM(returned_minor_units) AS returned_minor_units,
           MIN(dispatched_at) AS first_return_dispatch_at
    FROM qualifying_returns
    GROUP BY order_id, currency
), open_closings AS (
    SELECT rs.order_id, rs.currency,
           COUNT(DISTINCT s.business_date) AS open_closings
    FROM return_summary AS rs
    JOIN ontology_payments_qa.order_closing_snapshots AS s
      ON s.order_id = rs.order_id
     AND s.close_state = 'OPEN'
    JOIN ontology_payments_qa.daily_closings AS c
      ON c.business_date = s.business_date
     AND c.report_at < rs.first_return_dispatch_at
    GROUP BY rs.order_id, rs.currency
)
SELECT o.icn, o.rail, rs.currency, oc.open_closings,
       rs.return_documents, rs.returned_minor_units, o.principal_minor_units
FROM return_summary AS rs
JOIN open_closings AS oc
  ON oc.order_id = rs.order_id
 AND oc.currency = rs.currency
JOIN ontology_payments_qa.payment_orders AS o
  ON o.order_id = rs.order_id
 AND o.currency = rs.currency
WHERE oc.open_closings > 0;
