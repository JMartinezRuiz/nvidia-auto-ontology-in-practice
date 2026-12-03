WITH published AS (
  SELECT p.ci_id, p.published_at, p.reported_hostname AS hostname,
         p.ne_code, p.published_firmware, p.selected_event_id
  FROM ontology_cmdb.published_ci_images AS p
  WHERE p.published_at <= '2026-12-02T12:00:00Z'
),
eligible AS (
  SELECT p.*
  FROM published AS p
  JOIN ontology_cmdb.cis AS c ON c.id = p.ci_id
  WHERE c.environment_id = 'production'
),
evidence AS (
  SELECT e.hostname, e.ne_code, e.ci_id, e.published_firmware,
         o.source_record_key, o.reported_firmware,
         r.asset_id
  FROM eligible AS e
  LEFT JOIN ontology_cmdb.ci_reconciliation_events AS re
    ON re.event_id = e.selected_event_id
  LEFT JOIN ontology_cmdb.source_asset_observations AS o
    ON o.observation_id = re.observation_id
  LEFT JOIN ontology_cmdb.physical_asset_registry AS r
    ON r.serial_number = o.reported_serial
   AND r.ne_code = e.ne_code
),
groups AS (
  SELECT hostname, ne_code, COUNT(DISTINCT ci_id) AS ci_count,
         COUNT(DISTINCT asset_id) AS assets,
         COUNT(DISTINCT source_record_key) FILTER (WHERE source_record_key IS NOT NULL) AS source_keys
  FROM evidence
  GROUP BY hostname, ne_code
  HAVING COUNT(DISTINCT ci_id) >= 2
),
flags AS (
  SELECT e.hostname, e.ne_code,
         BOOL_OR(e.source_record_key IS NOT NULL) AS has_source,
         BOOL_OR(e.source_record_key IS NOT NULL AND e.asset_id IS NULL) AS has_unmatched_evidence,
         EXISTS (
           SELECT 1
           FROM evidence AS x
           WHERE x.hostname = e.hostname AND x.ne_code = e.ne_code
           GROUP BY x.source_record_key
           HAVING x.source_record_key IS NOT NULL
              AND COUNT(DISTINCT x.ci_id) > 1
              AND COUNT(DISTINCT x.reported_firmware) > 1
         ) AS firmware_reassignment
  FROM evidence AS e
  GROUP BY e.hostname, e.ne_code
)
SELECT g.hostname, g.ne_code, g.ci_count, g.assets,
       CASE
         WHEN f.firmware_reassignment THEN 'review reconciliation'
         WHEN g.assets < g.ci_count OR f.has_unmatched_evidence THEN 'more evidence'
         WHEN g.assets < g.ci_count THEN 'merge candidate'
         ELSE 'keep separate'
       END AS recommendation
FROM groups AS g
JOIN flags AS f USING (hostname, ne_code)
ORDER BY g.hostname, g.ne_code;
