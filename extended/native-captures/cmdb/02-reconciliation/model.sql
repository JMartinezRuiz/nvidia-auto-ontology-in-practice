WITH latest_images AS (
  SELECT DISTINCT ON (pci.ci_id)
    pci.ci_id, pci.published_at, pci.reported_hostname, pci.ne_code,
    pci.published_firmware, pci.selected_event_id
  FROM ontology_cmdb.published_ci_images AS pci
  WHERE pci.published_at::timestamptz <= TIMESTAMPTZ '2026-12-02 12:00:00+00'
  ORDER BY pci.ci_id, pci.published_at::timestamptz DESC
), published_records AS (
  SELECT li.ci_id, li.reported_hostname AS hostname, li.ne_code,
    li.published_firmware, e.event_id, o.source_id, o.source_record_key,
    o.reported_manufacturer, o.reported_serial, o.reported_firmware,
    r.asset_id
  FROM latest_images AS li
  JOIN ontology_cmdb.cis AS c ON c.id = li.ci_id AND c.status = 'active'
  JOIN ontology_cmdb.ci_reconciliation_events AS e
    ON e.event_id = li.selected_event_id AND e.ci_id = li.ci_id
  JOIN ontology_cmdb.source_asset_observations AS o
    ON o.observation_id = e.observation_id
  LEFT JOIN ontology_cmdb.physical_asset_registry AS r
    ON r.manufacturer = o.reported_manufacturer
    AND r.serial_number = o.reported_serial
    AND o.reported_serial IS NOT NULL
), grouped AS (
  SELECT hostname, ne_code, COUNT(DISTINCT ci_id) AS ci_count,
    COUNT(DISTINCT asset_id) AS assets,
    COUNT(DISTINCT ci_id) FILTER (WHERE asset_id IS NOT NULL) AS matched_ci_count,
    BOOL_OR(firmware_split) AS firmware_split
  FROM (
    SELECT pr.*, EXISTS (
      SELECT 1 FROM published_records AS other
      WHERE other.hostname = pr.hostname
        AND other.ne_code = pr.ne_code
        AND other.source_id = pr.source_id
        AND other.source_record_key = pr.source_record_key
        AND other.ci_id <> pr.ci_id
        AND other.published_firmware IS DISTINCT FROM pr.published_firmware
    ) AS firmware_split
    FROM published_records AS pr
  ) AS evidence
  GROUP BY hostname, ne_code
)
SELECT hostname, ne_code, ci_count, assets,
  CASE
    WHEN firmware_split THEN 'review reconciliation: the same source record is linked to multiple CIs with different published firmware; reconcile the firmware split before deciding identity'
    WHEN ci_count > 1 AND matched_ci_count = ci_count AND assets = 1 THEN 'merge candidate: all CIs match the same registered physical asset; review and merge duplicate identities'
    WHEN ci_count > 1 AND matched_ci_count = ci_count AND assets > 1 THEN 'keep separate: CIs match distinct registered physical assets; retain separate identities'
    ELSE 'more evidence: at least one CI lacks a manufacturer and serial registry match; obtain identifying evidence before merging or separating'
  END AS recommendation
FROM grouped
ORDER BY hostname, ne_code;
