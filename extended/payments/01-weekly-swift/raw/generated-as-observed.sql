WITH payment_types AS (
    SELECT p.order_id, r.message_type, 'received' AS direction
    FROM ontology_payments_month.payment_orders AS p
    JOIN ontology_payments_month.received_original_payment_messages AS r
      ON r.order_id = p.order_id
    WHERE r.received_rail = 'swift'
      AND p.direction = 'IN'
      AND p.received_date_et >= DATE '2026-11-23'
      AND p.received_date_et < DATE '2026-11-30'
    UNION
    SELECT p.order_id, d.message_type, 'sent' AS direction
    FROM ontology_payments_month.payment_orders AS p
    JOIN ontology_payments_month.dispatched_original_payment_messages AS d
      ON d.order_id = p.order_id
    WHERE d.dispatched_rail = 'swift'
      AND p.direction = 'OUT'
      AND d.first_dispatch_date_et >= DATE '2026-11-23'
      AND d.first_dispatch_date_et < DATE '2026-11-30'
)
SELECT message_type AS type, direction, COUNT(DISTINCT order_id) AS payment_count
FROM payment_types
GROUP BY message_type, direction
ORDER BY message_type, direction;
