WITH lineage AS (
 SELECT i.reported_hostname AS hostname, i.ne_code, c.service_id,
        o.source_id, o.source_record_key, o.captured_at, o.reported_firmware AS firmware,
        o.reported_serial AS serial, i.ci_id, i.published_at,
        e.reconciliation_identity AS identity, e.method,
        a.asset_id, a.component_slot AS slot
 FROM published_ci_images i
 JOIN cis c ON c.id=i.ci_id
 JOIN ci_reconciliation_events e ON e.event_id=i.selected_event_id AND e.ci_id=i.ci_id
 JOIN source_asset_observations o ON o.observation_id=e.observation_id
 LEFT JOIN physical_asset_registry a ON a.manufacturer=o.reported_manufacturer
   AND a.serial_number=o.reported_serial AND a.ne_code=i.ne_code AND a.service_id=c.service_id
 WHERE c.environment_id='production' AND o.captured_at<=e.decided_at
   AND e.decided_at<=i.published_at AND i.published_at<='2026-12-02T12:00:00Z'
), transitions AS (
 SELECT b.hostname, b.ne_code, b.slot, b.captured_at AS before_at, n.captured_at AS after_at,
        b.serial AS old_serial, n.serial AS new_serial, b.firmware AS old_firmware,
        n.firmware AS new_firmware, b.identity AS old_identity, n.identity AS new_identity,
        n.method AS new_method,
        e.change_ref, e.effective_at, old_life.to_state AS old_state, new_life.to_state AS new_state,
        CASE WHEN b.asset_id<>n.asset_id AND e.change_ref IS NOT NULL
                   AND old_life.to_state='retired' AND new_life.to_state='in_service'
             THEN 'verified replacement; keep distinct asset history'
             WHEN b.asset_id=n.asset_id AND b.serial=n.serial
                   AND b.firmware<>n.firmware AND n.method='hostname_fallback'
             THEN 'same hardware; review identity split'
             ELSE 'insufficient evidence; investigate' END AS disposition
 FROM lineage b
 JOIN lineage n ON n.hostname=b.hostname AND n.ne_code=b.ne_code AND n.service_id=b.service_id
   AND n.source_id=b.source_id AND n.source_record_key=b.source_record_key AND n.slot=b.slot
   AND n.captured_at>b.captured_at AND n.identity<>b.identity AND n.ci_id<>b.ci_id
 LEFT JOIN equipment_changes e ON e.service_id=b.service_id AND e.ne_code=b.ne_code
   AND e.component_slot=b.slot AND e.removed_asset_id=b.asset_id AND e.installed_asset_id=n.asset_id
   AND e.status='completed' AND e.effective_at>b.captured_at AND e.effective_at<=n.captured_at
 LEFT JOIN asset_lifecycle_events old_life ON old_life.change_ref=e.change_ref AND old_life.asset_id=b.asset_id
   AND old_life.effective_at=e.effective_at AND old_life.to_state='retired'
 LEFT JOIN asset_lifecycle_events new_life ON new_life.change_ref=e.change_ref AND new_life.asset_id=n.asset_id
   AND new_life.effective_at=e.effective_at AND new_life.to_state='in_service'
 WHERE NOT EXISTS (SELECT 1 FROM lineage middle WHERE middle.source_id=b.source_id
   AND middle.source_record_key=b.source_record_key AND middle.captured_at>b.captured_at
   AND middle.captured_at<n.captured_at)
)
SELECT * FROM transitions ORDER BY hostname;
