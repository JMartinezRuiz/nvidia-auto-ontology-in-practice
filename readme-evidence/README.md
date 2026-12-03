# README run index

The front page shows a selected set of successful scoped results, not a pass rate. Short reader-facing questions are not presented as verbatim prompts where the recorded request specified dates, scope or output columns. All records are synthetic.

| Case | Recorded run | Independent comparison |
| --- | --- | --- |
| Weekly SWIFT | [Exact question, answer and query envelope](../extended/payments/01-weekly-swift/raw/payments-9.json) | [Order-level control](../extended/payments/01-weekly-swift/raw/order-level-control.csv) |
| Monthly audit | [Exact request, stages and rows](../extended/payments/02-monthly-audit/raw/live-evidence.json) | [Independent aggregate](../extended/payments/02-monthly-audit/raw/independent-order-aggregate.csv) |
| SWIFT incident | [Archived exact run](payments-incident/observed-model-result.json) | [Currency-row comparison](payments-incident/comparison.csv) |
| Inventory count | [Exact new run](cmdb/clean-inventory.json) | [Independent CMDB checks](cmdb/independent-checks.json) |
| Harbor identity | [Exact new run](cmdb/clean-duplicates-harbor-v2.json) | [Independent CMDB checks](cmdb/independent-checks.json) |
| Restore readiness | [Exact new run](cmdb/clean-recovery-v2.json) | [Independent CMDB checks](cmdb/independent-checks.json) |

The CMDB capture on the front page is from the earlier successful [recovery investigation](../extended/cmdb/appendix-recovery/README.md), which used whole days. It is not a screenshot of the fresh elapsed-days repeat. Broader duplicates and isolated physical replacement controls remain in [the Extended dossier](../EXTENDED.md).
