WITH ranked_images AS (
  SELECT pci.*, ROW_NUMBER() OVER (PARTITION BY pci.ci_id ORDER BY pci.published_at DESC) AS image_rank
  FROM ontology_cmdb.published_ci_images AS pci
  WHERE pci.published_at <= '2026-12-02T12:00:00Z'
), latest_active AS (
  SELECT ri.ci_id, ri.reported_hostname AS hostname, ri.ne_code, ri.published_firmware, ri.selected_event_id
  FROM ranked_images AS ri
  JOIN ontology_cmdb.cis AS ci ON ci.id = ri.ci_id
  WHERE ri.image_rank = 1
    AND ci.status = 'active'
    AND ci.environment_id = 'production'
), evidence AS (
  SELECT la.ci_id, la.hostname, la.ne_code, la.published_firmware,
         obs.source_id, obs.source_record_key, obs.reported_firmware,
         CASE WHEN NULLIF(obs.reported_serial, '') IS NOT NULL
                    AND NULLIF(obs.reported_manufacturer, '') IS NOT NULL
              THEN par.asset_id END AS matched_asset_id
  FROM latest_active AS la
  LEFT JOIN ontology_cmdb.ci_reconciliation_events AS ev
    ON ev.event_id = la.selected_event_id AND ev.ci_id = la.ci_id
  LEFT JOIN ontology_cmdb.source_asset_observations AS obs
    ON obs.observation_id = ev.observation_id
  LEFT JOIN ontology_cmdb.physical_asset_registry AS par
    ON par.manufacturer = obs.reported_manufacturer
   AND par.serial_number = obs.reported_serial
), grouped AS (
  SELECT e.hostname, e.ne_code,
         COUNT(DISTINCT e.ci_id) AS ci_count,
         COUNT(DISTINCT e.matched_asset_id) AS assets,
         COUNT(DISTINCT e.ci_id) FILTER (WHERE e.matched_asset_id IS NOT NULL) AS matched_ci_count,
         BOOL_OR(e.source_id IS NOT NULL AND EXISTS (
           SELECT 1
           FROM evidence AS other
           WHERE other.source_id = e.source_id
             AND other.source_record_key = e.source_record_key
             AND other.ci_id <> e.ci_id
             AND other.reported_firmware IS DISTINCT FROM e.reported_firmware
         )) AS firmware_split
  FROM evidence AS e
  GROUP BY e.hostname, e.ne_code
)
SELECT hostname, ne_code, ci_count, assets,
       CASE
         WHEN firmware_split THEN 'review reconciliation'
         WHEN assets >= 2 THEN 'keep separate'
         WHEN matched_ci_count >= 2 AND assets = 1 THEN 'merge candidate'
         ELSE 'more evidence'
       END AS recommendation
FROM grouped
ORDER BY hostname, ne_code;
