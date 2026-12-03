WITH affected_dispatch_events AS (
    SELECT DISTINCT
        d.order_id,
        d.dispatch_key,
        r.response_at AS no_ack_at
    FROM ontology_payments_month.network_dispatches AS d
    JOIN ontology_payments_month.network_responses AS r
      ON r.order_id = d.order_id
     AND r.dispatch_key = d.dispatch_key
    WHERE d.rail = 'swift'
      AND r.kind = 'TRANSPORT'
      AND r.status = 'NO_ACK'
      AND r.response_at >= TIMESTAMPTZ '2026-11-30 09:05:00 America/New_York'
      AND r.response_at <  TIMESTAMPTZ '2026-11-30 09:25:00 America/New_York'
),
affected_orders AS (
    SELECT DISTINCT ad.order_id, po.currency
    FROM affected_dispatch_events AS ad
    JOIN ontology_payments_month.payment_orders AS po
      ON po.order_id = ad.order_id
),
affected_totals AS (
    SELECT currency, COUNT(DISTINCT order_id) AS affected_orders
    FROM affected_orders
    GROUP BY currency
),
dispatch_totals AS (
    SELECT ao.currency, COUNT(DISTINCT nd.dispatch_key) AS swift_dispatches
    FROM affected_orders AS ao
    JOIN ontology_payments_month.network_dispatches AS nd
      ON nd.order_id = ao.order_id
     AND nd.rail = 'swift'
    GROUP BY ao.currency
),
settled_orders AS (
    SELECT DISTINCT ao.currency, ad.order_id
    FROM affected_dispatch_events AS ad
    JOIN affected_orders AS ao
      ON ao.order_id = ad.order_id
    WHERE EXISTS (
        SELECT 1
        FROM ontology_payments_month.network_responses AS br
        WHERE br.order_id = ad.order_id
          AND br.dispatch_key = ad.dispatch_key
          AND br.kind = 'BUSINESS'
          AND br.status = 'SETTLEMENT_REPORTED'
          AND br.response_at > ad.no_ack_at
    )
      AND NOT EXISTS (
        SELECT 1
        FROM ontology_payments_month.network_responses AS ack
        WHERE ack.order_id = ad.order_id
          AND ack.dispatch_key = ad.dispatch_key
          AND ack.kind = 'TRANSPORT'
          AND ack.status = 'ACK'
    )
),
settlement_totals AS (
    SELECT currency, COUNT(DISTINCT order_id) AS settled_without_ack
    FROM settled_orders
    GROUP BY currency
),
duplicate_totals AS (
    SELECT ao.currency, COUNT(DISTINCT ia.attempt_id) AS suppressed_duplicates
    FROM affected_orders AS ao
    JOIN ontology_payments_month.intake_attempts AS ia
      ON ia.order_id = ao.order_id
    WHERE ia.outcome = 'DUPLICATE'
    GROUP BY ao.currency
)
SELECT
    at.currency,
    at.affected_orders,
    COALESCE(dt.swift_dispatches, 0) AS swift_dispatches,
    COALESCE(st.settled_without_ack, 0) AS settled_without_ack,
    COALESCE(du.suppressed_duplicates, 0) AS suppressed_duplicates
FROM affected_totals AS at
LEFT JOIN dispatch_totals AS dt USING (currency)
LEFT JOIN settlement_totals AS st USING (currency)
LEFT JOIN duplicate_totals AS du USING (currency)
ORDER BY at.currency;
