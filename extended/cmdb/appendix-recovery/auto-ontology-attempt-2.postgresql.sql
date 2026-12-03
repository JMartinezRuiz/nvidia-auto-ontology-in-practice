WITH snapshot AS (
  SELECT TIMESTAMPTZ '2026-12-02 12:00:00+00' AS at
),
eligible AS (
  SELECT s.id AS service_id, s.name AS service_name, a.id AS application_id, a.name AS application_name,
         rp.backup_max_age_hours, rp.restore_max_age_days, sn.at
  FROM ontology_cmdb.services s
  JOIN ontology_cmdb.service_portfolio_links spl ON spl.service_id = s.id
  JOIN ontology_cmdb.business_applications a ON a.id = spl.application_id
  JOIN ontology_cmdb.recovery_policies rp ON rp.service_id = s.id
  JOIN ontology_cmdb.backup_jobs bj ON bj.service_id = s.id AND bj.enabled = 1
  CROSS JOIN snapshot sn
  WHERE s.environment_id = 'production' AND s.status = 'active'
),
last_backup AS (
  SELECT e.service_id, MAX(be.observed_at) AS observed_at
  FROM eligible e
  JOIN ontology_cmdb.backup_jobs bj ON bj.service_id = e.service_id AND bj.enabled = 1
  JOIN ontology_cmdb.backup_evidence be ON be.job_id = bj.id
  WHERE be.activity = 'backup' AND be.status = 'passed'
    AND be.observed_at <= e.at
  GROUP BY e.service_id
),
last_restore AS (
  SELECT e.service_id, MAX(be.observed_at) AS observed_at
  FROM eligible e
  JOIN ontology_cmdb.backup_jobs bj ON bj.service_id = e.service_id AND bj.enabled = 1
  JOIN ontology_cmdb.backup_evidence be ON be.job_id = bj.id
  WHERE be.activity = 'restore' AND be.status = 'passed'
    AND be.observed_at <= e.at
  GROUP BY e.service_id
),
qualified AS (
  SELECT e.*, lr.observed_at AS last_restore_at,
         FLOOR(EXTRACT(EPOCH FROM (e.at - lr.observed_at)) / 86400)::integer AS whole_days_since_restore
  FROM eligible e
  JOIN last_backup lb ON lb.service_id = e.service_id
  JOIN last_restore lr ON lr.service_id = e.service_id
  WHERE lb.observed_at >= e.at - make_interval(hours => e.backup_max_age_hours)
)
SELECT application_id, application_name, whole_days_since_restore, restore_max_age_days,
       whole_days_since_restore > restore_max_age_days AS beyond_restore_policy
FROM qualified
ORDER BY whole_days_since_restore DESC, application_name;
