# NVIDIA Auto Ontology in almost-real scenarios

Can you ask a production database, with all its complexity, the kind of question an analyst or an executive would ask and get the right answer?

To try it out, I used two mock systems: a payment router and a configuration management database (CMDB). The data is synthetic, but the databases have some of the wrinkles you would deal with in production. A payment can show up in several places before it reaches the network. Two CMDB records can have the same name and still refer to different machines.

I gave Auto Ontology read-only accounts for selected tables and views, plus short descriptions and a few basic business definitions. It could explore what was available. I didn't give it a detailed data dictionary or the queries I'd use to check its answers.

### Where NVIDIA Auto Ontology fits

[NVIDIA Auto Ontology](https://github.com/NVIDIA/auto-ontology) uses the database catalog to turn a question into SQL, runs it against the source and shows the results. NVIDIA's [reference configuration](https://github.com/NVIDIA/auto-ontology/blob/v1.3.0/.env.example) uses Nemotron, which [can be served locally on suitable hardware](https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Lightning-30B-A3B-NVFP4). For this experiment I built a connector for **GPT-6 Luna via Codex**. I chose Luna deliberately as a more modest option than a flagship model. The labs and database queries were local; Luna inference wasn't. I didn't benchmark Luna against Nemotron.

![How the two mock apps, their databases, NVIDIA Auto Ontology and the Codex connector fit together](extended/diagrams/architecture-databases.svg)

[Payments Router](#payments-router-mock) · [CMDB Registry](#cmdb-registry-mock) · [Setup and permissions](implementation.md)

## The tests

These are six runs whose results matched separate checks against the source data. The questions below are written as someone might ask them at work. If the actual prompt also specified dates, scope or output format, you can find the exact wording alongside the generated SQL. I used chat screenshots where I had them for the featured run; the other figures are tables rendered from saved results.

## Payments Router mock

The router simulates 47,219 orders across SWIFT, Fedwire and FedNow. Orders, incoming messages, dispatches and network responses are stored separately. One payment can leave several records behind, even if it only went out once. [See the router monitor](extended/shared-captures/payment-router-monitor.png).

### 1. How many SWIFT payments did we receive and send last week, by type?

For November 23–29, 2026, the chat returned **345 received and 714 sent** across `pacs.008` and `pacs.009`. The weekly report counts payment orders once and splits them by original message type and direction. The totals matched the control for that week, but the audit found a boundary example where using the wrong receipt clock can swap orders without changing the totals.

<img src="assets/swift-weekly-results.png" width="520" alt="Native chat showing the weekly SWIFT question, counts by type, and grouped chart">

<details>
<summary>Show generated SQL and run evidence</summary>

```sql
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
```

[Exact prompt and result](extended/payments/01-weekly-swift/raw/payments-9.json) · [SQL screenshot](assets/swift-weekly-sql.png) · [Independent check and boundary test](extended/payments/01-weekly-swift/README.md)

</details>


### 2. How many SWIFT and Fedwire payments did we receive and send each month?

This is the sort of extract I'd want for a monthly audit. An incoming payment is counted when it first reaches us; an outgoing one is counted when it actually goes to the network. Using the order's creation date instead would shift **91 sent orders** between months in this replay. The six rows matched the control: **17,740 orders** in the observed period, **11,026** of them in November, the only full month.

<img src="assets/monthly-audit-answer.png" width="520" alt="Native Auto Ontology chat showing the monthly audit prompt and six rows of counts">

<details>
<summary>Show generated SQL and run evidence</summary>

```sql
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
```

[Exact prompt and result](extended/payments/02-monthly-audit/raw/model-run-repo-export.json) · [SQL screenshot](extended/native-captures/payments/02-monthly-volume/archived-native-sql-detail.png) · [Independent check](extended/payments/02-monthly-audit/README.md)

</details>


### 3. How many SWIFT payments went unacknowledged during the November 30 incident but were later reported settled?

Operations might need to know which apparent send failures actually made it through. Auto Ontology matched the transport exception to the later business response on the **same dispatch**. It found **five orders**, three EUR and two USD, in the 09:05–09:25 ET exception window. The network reported them settled; these records don't prove that the ledger posted the funds.

<img src="readme-evidence/figures/swift-incident.svg" width="700" alt="Saved result: three EUR and two USD orders later reported settled without a technical acknowledgment">

<details>
<summary>Show generated SQL and run evidence</summary>

```sql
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
```

[Exact prompt](readme-evidence/payments-incident/original-prompt.txt) · [Saved answer](readme-evidence/payments-incident/observed-model-result.json) · [Independent check](readme-evidence/payments-incident/comparison.csv)

</details>


## CMDB Registry mock

The inventory contains 504 machines. The physical asset records, the scanner's observations and the configuration items published after reconciliation are kept separately. The registry also tracks services, owners and recovery evidence. [See the analyst desk](extended/shared-captures/cmdb-analyst-desk.png).

### 1. How many service instances are in the CMDB, across all environments and statuses?

A baseline before asking harder questions: do we mean application names or the instances running in each environment? Auto Ontology counted the service instances and returned **42**, which matched a direct read of the source inventory.

<img src="readme-evidence/figures/cmdb-inventory.svg" width="700" alt="Saved query result: 42 service instances">

<details>
<summary>Show generated SQL and run evidence</summary>

```sql
SELECT COUNT(*) AS service_instance_count FROM ontology_cmdb.services
```

[Exact prompt and result](readme-evidence/cmdb/clean-inventory.json) · [Independent check](readme-evidence/cmdb/independent-checks.json) · [Earlier native capture](extended/native-captures/cmdb/01-inventory/04-final-results.png)

</details>


### 2. Are the two CMDB records named harbor-array-01 really duplicates?

A hostname search makes this look like a cleanup job. Following the observation used to publish each record, then matching the serial and manufacturer to the physical inventory, shows **two different controllers**: `TC-91-A` and `TC-91-B`. Both records should stay.

<img src="readme-evidence/figures/cmdb-harbor.svg" width="700" alt="Saved results showing each configuration item, its serial, and its distinct physical asset">

<details>
<summary>Show generated SQL and run evidence</summary>

```sql
SELECT image.ci_id, observation.reported_serial AS serial, asset.asset_id
FROM ontology_cmdb.published_ci_images AS image
JOIN ontology_cmdb.ci_reconciliation_events AS event
ON image.selected_event_id = event.event_id
JOIN ontology_cmdb.source_asset_observations AS observation
ON event.observation_id = observation.observation_id
JOIN ontology_cmdb.physical_asset_registry AS asset
ON observation.reported_serial = asset.serial_number
AND observation.reported_manufacturer = asset.manufacturer
WHERE image.reported_hostname = 'harbor-array-01'
AND image.published_at <= '2026-12-02T12:00:00Z'
AND event.decided_at <= image.published_at
AND observation.captured_at <= image.published_at
AND asset.recorded_at <= '2026-12-02T12:00:00Z'
```

[Exact prompt and result](readme-evidence/cmdb/clean-duplicates-harbor-v2.json) · [Independent check](readme-evidence/cmdb/independent-checks.json) · [Related native reconciliation capture](extended/native-captures/cmdb/02-reconciliation/04-final-results.png)

</details>


### 3. Which production apps have fresh backups but are overdue for another restore test?

A recent backup doesn't tell you when the team last proved it could restore the service. The query used the latest successful backup and restore and checked each against its service policy. Among active or degraded production services with a successful restore on record, **Penny Witness** was overdue at **92.25 days** against a 60-day limit. **Always Monday Pay** was within policy at **20.25 days**. The check used the December 2 snapshot at noon UTC.

<img src="readme-evidence/figures/cmdb-recovery.svg" width="700" alt="Saved results showing Penny Witness overdue and Always Monday Pay still within policy">

<details>
<summary>Show generated SQL and run evidence</summary>

```sql
WITH cutoff AS (SELECT TIMESTAMPTZ '2026-12-02 12:00:00+00' AS as_of),
eligible_services AS (SELECT s.id AS service_id, ba.name AS app_name, rp.backup_max_age_hours, rp.restore_max_age_days
FROM ontology_cmdb.business_applications AS ba
JOIN ontology_cmdb.service_portfolio_links AS spl
ON spl.application_id = ba.id
JOIN ontology_cmdb.services AS s
ON s.id = spl.service_id
JOIN ontology_cmdb.recovery_policies AS rp
ON rp.service_id = s.id
WHERE s.environment_id = 'production'
AND s.status IN ('active', 'degraded')),
evidence AS (SELECT bj.service_id, MAX(be.observed_at) FILTER (WHERE be.activity = 'backup'
AND be.status = 'passed'
AND be.observed_at <= cutoff.as_of
AND be.observed_at >= cutoff.as_of - (es.backup_max_age_hours * INTERVAL '1 hour')) AS fresh_backup_at, MAX(be.observed_at) FILTER (WHERE be.activity = 'restore'
AND be.status = 'passed'
AND be.observed_at <= cutoff.as_of) AS last_restore_at
FROM eligible_services AS es
JOIN ontology_cmdb.backup_jobs AS bj
ON bj.service_id = es.service_id
AND bj.enabled = 1
JOIN ontology_cmdb.backup_evidence AS be
ON be.job_id = bj.id
CROSS
JOIN cutoff
GROUP BY bj.service_id) SELECT es.app_name, CAST(EXTRACT(EPOCH
FROM (cutoff.as_of - evidence.last_restore_at)) / 86400 AS NUMERIC) AS days_since_restore, (cutoff.as_of - evidence.last_restore_at > es.restore_max_age_days * INTERVAL '1 day') AS overdue
FROM eligible_services AS es
JOIN evidence
ON evidence.service_id = es.service_id
CROSS
JOIN cutoff
WHERE evidence.fresh_backup_at IS NOT NULL
AND evidence.last_restore_at IS NOT NULL
ORDER BY es.app_name
```

[Exact prompt and result](readme-evidence/cmdb/clean-recovery-v2.json) · [Independent check](readme-evidence/cmdb/independent-checks.json) · [Earlier native chart, reported in whole days](extended/cmdb/screenshots/cmdb-restore-age.png)

</details>


## What I'd take from this

The service count was a quick lookup. The incident and reconciliation questions were more useful tests: the answer was spread across records that an analyst would otherwise have to pull together by hand. All six results here checked out within their stated scope. That doesn't make every generated query right for every date range or dataset, as the weekly boundary example shows.

[Extended evidence](EXTENDED.md) has the full audit, schema notes, screenshots and counterexamples. The [run index](readme-evidence/) points to the evidence for the six examples on this page.
