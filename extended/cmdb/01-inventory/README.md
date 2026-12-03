# 01 — Count service instances, not application names

**Question sent:** Using only the synthetic CMDB v5 source, how many service instances are present in the snapshot? Include all environments and states. Return one row with a column named total_services.

**Answer:** 42. An intentionally easy calibration against a single relation, not evidence of an advantage on complex joins.

## Data and result granularity

The counted entity is `services.id`, one separately managed service instance/deployment, not a CI or a logical application. Each row carries a status and an environment. `service_portfolio_links.service_id` links an instance to a portfolio record in `business_applications.id`; multiple instances can link to the same application. The query does not need those joins. The delivered enrichments use left joins so the ledger does not silently drop an unlinked service.

| Environment | Counts |
| --- | --- |
| Production | 17 active + 1 degraded + 1 retired = 19 |
| Preproduction | 7 active |
| Development | 7 active + 1 planned = 8 |
| Recovery | 8 active |
| **Overall** | **42** |

- Counting active rows only returns **39**, not 42. Counting production only returns **19**. Counting business applications returns **22**, of which **21** are linked by the portfolio-link table. Counting readable names or labels is not a substitute for the service primary key.
- Several Customer Portal service instances map to Front Desk Deluxe. You can see separate environment rows in the app screenshot.

## What Auto Ontology actually did

1. Received the scoped natural-language question. The output schema requested one alias, `total_services`.
2. The SQL-agent timeline started at 0.30 s, finished at 10.77 s and passed to `format_and_respond`; the saved record contains no errors.
3. It emitted `SELECT COUNT(*) AS total_services FROM ontology_cmdb.services` and returned the expected single row.
4. The file `independent-control.sqlite.sql` rechecks the same unit directly on the synthetic snapshot. The control script compares exact rows; the breakdown supplies another counting path. None of this measures analyst time saved.

### Artifacts

- [Actual model answer, exact question, SQL, stages and timing](isolated-model-run.json) · [Generated PostgreSQL](model-generated.postgresql.sql)
- [Independent SQL](independent-control.sqlite.sql) · [Control row](control-result.csv) · [42 individual instances](service-instances.csv) · [Environment and status breakdown](breakdown-by-environment-and-state.csv) · [Counting units compared](counting-units.csv)
- [Service inventory screenshot](../screenshots/cmdb-services.png) · [Standalone chart built from the rows](../visuals/01-inventory.svg). There is no saved native chat screen for this exact count; the JSON is the direct model record.
