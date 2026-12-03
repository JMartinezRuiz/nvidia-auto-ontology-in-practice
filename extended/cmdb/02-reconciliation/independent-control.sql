WITH evidence AS (
 SELECT i.reported_hostname AS hostname,i.ne_code,i.ci_id,
   o.source_id,o.source_record_key,o.reported_serial,o.reported_firmware,
   a.asset_id,a.component_slot
 FROM published_ci_images i
 JOIN cis c ON c.id=i.ci_id
 JOIN ci_reconciliation_events e ON e.event_id=i.selected_event_id AND e.ci_id=i.ci_id
 JOIN source_asset_observations o ON o.observation_id=e.observation_id
 LEFT JOIN physical_asset_registry a ON a.manufacturer=o.reported_manufacturer
   AND a.serial_number=o.reported_serial AND a.lifecycle_state='in_service'
   AND a.ne_code=i.ne_code AND a.service_id=c.service_id
 WHERE c.environment_id='production' AND c.status='active'
   AND i.published_at <= '2026-12-02T12:00:00Z'
   AND NOT EXISTS (SELECT 1 FROM published_ci_images q WHERE q.ci_id=i.ci_id
    AND q.published_at>i.published_at AND q.published_at<='2026-12-02T12:00:00Z')
), raw_key_splits AS (
 SELECT hostname,ne_code,source_id,source_record_key FROM evidence
 WHERE reported_firmware IS NOT NULL GROUP BY hostname,ne_code,source_id,source_record_key
 HAVING COUNT(DISTINCT ci_id)>1 AND COUNT(DISTINCT reported_firmware)>1
), grouped AS (
 SELECT hostname,ne_code,COUNT(DISTINCT ci_id) AS ci_count,COUNT(DISTINCT asset_id) AS assets,
   COUNT(*)-COUNT(asset_id) AS missing_evidence
 FROM evidence GROUP BY hostname,ne_code HAVING COUNT(DISTINCT ci_id)>1
)
SELECT g.hostname,g.ne_code,g.ci_count,g.assets,
 CASE WHEN EXISTS(SELECT 1 FROM raw_key_splits s WHERE s.hostname=g.hostname AND s.ne_code=g.ne_code)
      THEN 'review reconciliation'
      WHEN g.missing_evidence>0 THEN 'more evidence'
      WHEN g.assets=g.ci_count THEN 'keep separate'
      WHEN g.assets=1 THEN 'merge candidate'
      ELSE 'more evidence' END AS recommendation
FROM grouped g ORDER BY g.hostname;
