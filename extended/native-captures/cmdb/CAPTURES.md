# CMDB — native Auto Ontology screenshot evidence

## What is original?

- **Case 01: inventory.** The first recorded native API run is the [archived model response](../../cmdb/01-inventory/isolated-model-run.json), with its [original SQL](../../cmdb/01-inventory/model-generated.postgresql.sql). No browser screenshot of that exact original run is archived.
- **Case 02: reconciliation.** The [original attempt-by-attempt records](../../cmdb/02-reconciliation/README.md#model-attempts-and-why-the-sql-differed) distinguish the stale catalog failure, first valid result (3/4), class-code false negative (empty result), and clarified result (4/4). They preserve separate SQL when it existed. No browser screenshot of an exact original reconciliation attempt is archived.
- **Case 03: replacement versus identity split. Control only.** Its [seven-table SQLite control](../../cmdb/03-replacement-control/independent-control.sqlite.sql), [result rows](../../cmdb/03-replacement-control/reproduced-control.csv) and [negative checks](../../cmdb/03-replacement-control/negative-control-results.csv) are the evidence. Forge exists only in the isolated fixture; this case has **no native Auto Ontology run or screenshot**. [The Registry’s example screenshot](../../cmdb/screenshots/cmdb-source-precedence.png) is a product screen, not evidence of an Auto Ontology result or of Forge in the shared catalog.
- **Recovery appendix.** [Actual original native chart](../../cmdb/screenshots/cmdb-restore-age.png), [native thread screenshot](../../cmdb/screenshots/recovery-attempt-3-native-thread.png) and [exact SQL](../../cmdb/appendix-recovery/auto-ontology-attempt-3.postgresql.sql) show a different, original recovery run. Do not re-use it as Case 03 proof.

## What is a new reproduction?

The screenshots in this folder, when labeled “live,” are captured while the native Auto Ontology chat is still processing a new request. They are not HTML reconstructions or retrospective crops styled as progress. The browser uses the synthetic, read-only CMDB source, separate from Payments Lab. Captures omit the browser chrome and unrelated conversation history. A final SQL screenshot may show only part of a long query; the corresponding `model.sql` is complete. The independent SQL remains separately identifiable and is not necessarily the SQL produced by the new run.

| Case | Actual progress (new) | Generated SQL and result (new) |
| --- | --- | --- |
| **01 · Service inventory** | [Compact capture](01-inventory/01-live-progress-detail.png) · [Larger capture](01-inventory/01-live-progress.png) | [Actual native SQL and total of 42](01-inventory/03-result-with-sql-detail.png) · [Complete extracted SQL](01-inventory/model.sql) · [Recorded response](01-inventory/run.json) |
| **02 · Storage reconciliation** | [Compact capture](02-reconciliation/01-live-progress-detail.png) · [Larger capture](02-reconciliation/01-live-progress.png) | [Query visible in the native UI](02-reconciliation/03-result-with-sql-detail.png) · [Four-row native results table](02-reconciliation/04-final-results-detail.png) · [Complete extracted SQL](02-reconciliation/model.sql) · [Recorded response](02-reconciliation/run.json) |
| **03 · Hardware replacement** | Not applicable | Independent control only. See the original artifacts linked above. |


The new inventory run returned 42 in 65.817 seconds including UI stages. The new reconciliation run took 51.867 seconds and returned four rows; their group identifiers, NE identifiers, CI counts, distinct matched-asset counts, and disposition prefixes all matched the deterministic control. These are two new observations, not a performance comparison. In both captures the exact originally recorded question was re-used, but the new model can produce different SQL.

The native stream emitted SQL events but the processing-and-SQL display was too brief to retain in a single verified frame. The gallery therefore shows **separate live-progress and final native SQL frames**; it does not claim the finished SQL frame was still processing. Files named `*-detail.png` are pixel crops of the corresponding larger browser captures, not styled reconstructions. The full returned query is provided in the `model.sql` alongside each case.
