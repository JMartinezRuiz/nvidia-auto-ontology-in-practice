# Validation notes

The evaluation checks whether a business question yields a result that can be inspected and compared with the source data. An answer that happens to match can still have the wrong logic. Execution latency is reported separately from analyst effort; the experiments did not time analysts doing the same work by hand.

## Payment Lab

| Test | Observed result |
| --- | --- |
| Weekly SWIFT reporting | Four versioned result rows; 345 received and 714 sent. The family grouping on the case page is derived from those rows. |
| Monthly SWIFT and Fedwire audit | All six model rows matched both raw router records and approved source views (104.85 s end to end). Only November has full coverage. |
| Fedwire original payment families | 6,792 `pacs.008` and 3,525 `pacs.009` in the Oct. 19–Dec. 2 replay. Counts are by distinct order, not all network messages. |
| Closing carryover, detailed | Six rows matched independent PostgreSQL source-table controls. 109.22 s end to end. |
| Partial returns after reported settlement | Two rows matched independent PostgreSQL source-table controls, by order and currency. 163.63 s end to end. |

A separate, narrower Nov. 24–30 suite matched the independent PostgreSQL references for its **seven scoped checks**: closing carryover, ACK without a first business response, p95 first response by rail, suppressed retries, repeated open closings, full and partial returns by currency, and export of 150 ordered detail rows. Its observed end-to-end times were about 29–53 seconds. These are separate tests, not independent evidence for a global accuracy score.

**Failure worth keeping:** in a follow-up, “status at close” mapped to the payment order state instead of the closing snapshot classification. Naming the desired classification fixed the scoped query. A plausible-looking subtotal was not enough to validate it.

## CMDB Lab

| Test | Observed result |
| --- | --- |
| Service instance count | 42, matching the independent control; includes all environments and states. |
| Replacement versus identity split | Two positive classifications and three negative controls passed on an isolated CMDB fixture. No new NVIDIA Auto Ontology run is claimed for that contrast. |
| Storage CI reconciliation | 3/4 on the first valid run, zero rows on the intermediate attempt, and 4/4 after clarifying scope and evidence. The deterministic control agreed on SQLite and PostgreSQL. |
| Recovery readiness | Verified Penny Witness as overdue for a restore test. The refined control enforced the cutoff before aggregating evidence and kept jobs without a restore in scope. |
| Superseded production route | Identified two synthetic applications, Front Desk Deluxe and Receipt Goblin, still using the superseded route. |
| Ownership certification after handoff | A run missed Procure-a-Saurus because it required the historical owner to be active. The current-owner rule should not apply to historical evidence. |

A stale-catalog reconciliation run did not produce SQL and was excluded from the 3/4 classification comparison. Timeouts and empty responses are not evidence that the inventory has no anomalies.

## Scope and publication

- Results are from synthetic, scoped workloads. No claim is made about production performance, bank certification or safe automated merges.
- The screenshots show the lab chat. The extracts are intentionally small and do not provide a full runnable benchmark. The repos, credentials, service addresses and database dumps are excluded.
- Generated queries were checked for the counted entity, duplicate suppression, temporal cutoffs, source coverage and compared values. The safest use is to surface evidence and draft a query for review, not to replace fixed operational controls.
