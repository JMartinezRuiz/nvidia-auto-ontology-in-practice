# Appendix — A current backup is not a proven recovery

This is a separate six-table workbench example, not part of the investigation numbering. It is included because original native chat and SQL captures are available. As-of time: 2026-12-02 12:00 UTC.

Apply production/service status scope via the service portfolio links, select enabled backup jobs and policies, independently find the latest successful backup and successful restore at or before cutoff, apply the policy's maximum backup age, then compare recovery evidence with the restore policy. Don't exclude a job just because no passed restore exists unless the question specifically requests a comparison among jobs with one. Prefer a separate “no restore recorded” flag over filling NULL with zero.

| Attempt | Observed output | Important scope difference |
| --- | --- | --- |
| 1 · [Raw](auto-ontology-attempt-1.json) · [SQL](auto-ontology-attempt-1.postgresql.sql) | Penny Witness, 92 whole days, overdue | Single result; saved native renderer returned KPI data. |
| 2 · [Raw](auto-ontology-attempt-2.json) · [SQL](auto-ontology-attempt-2.postgresql.sql) | Penny Witness, 92 days, 60-day threshold, overdue | Single result again; active-only interpretation did not include degraded services. |
| 3 · [Raw](auto-ontology-attempt-3.json) · [SQL](auto-ontology-attempt-3.postgresql.sql) | Penny Witness 92 days, Always Monday Pay 20 days | Explicit active/degraded services and successful restore by cutoff; native bar chart recorded. |

[Penny Witness policy evidence in mock Registry](../screenshots/cmdb-restore-evidence.png) and [original native chart](../screenshots/cmdb-restore-age.png). The folder [screenshots](../screenshots/) also has all three raw/SQL screenshot pairs, plus the third native thread. No chart here is cited as proof of Case 03; those are unrelated analyses.
