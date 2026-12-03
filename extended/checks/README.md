# Independent double-check

This review asks two different questions: **can the same evidence be reproduced**, and **does the generated SQL behave when a plausible input changes**? Re-running five saved statements does not measure model reliability, and a control-only case is not a model result. No new inference was needed.

## Replay of preserved evidence

| Case | Fresh PostgreSQL execution, read-only | Independent check |
| --- | --- | --- |
| Payments 01: weekly SWIFT | Exact archived SQL, scoped reader; four versioned type/direction rows matched. | Independent raw SQL returned the same **1,059** order-level rows (345 received and 714 sent); portable regrouping matched. |
| Payments 02: monthly SWIFT and Fedwire | Exact archived SQL, scoped reader; six month/rail rows matched. | Independent raw SQL returned exactly **17,740** order-level rows; November alone was **11,026**. For **91** outbound orders, the intake and dispatch months differ. |
| Payments 03: partial returns | Exact archived SQL, scoped QA reader; two rows and all **14** fields matched. | Independent raw SQL returned the same **four** qualifying return-document rows in the separate short fixture. The strict controls use ET and enforce a partial amount; the model does neither. |
| CMDB 01: service inventory | Exact SQL from the native repeat, scoped reader; **42** matched. | The portable control counted the same 42 synthetic instances including all environments and states. |
| CMDB 02: reconciliation | Exact SQL from the native repeat, scoped reader; all four hostname/NE keys, CI counts, asset counts and disposition prefixes matched. | The portable control classified all **four** groups. The scratch tests below establish scope weaknesses in the exact native repeat, not in the independent control. |
| CMDB 03: replacement vs identity split | Not applicable: **no model run**. | Portable SQLite reproduction: both baseline dispositions matched, all three existing negative controls passed, and the baseline was unchanged after rollback. |

Payment cases 01–02 use the extended replay and case 03 uses the short QA replay. Reconciliation compares the recommendation category, not narrative wording. Exact original queries, input dates, screenshots and source projections remain linked from the corresponding case; this page reports additional validation, not a substitute result.

## Payments 01 · Same total, different order

The model query uses the order-intake clock on the inbound side. The receipt-clock comparison uses the capture timestamp of the first received original message. On the published weekly extract, the membership sets match at **345 inbound orders**. An isolated PostgreSQL fixture put two SWIFT payments of the same family around the two edges of the requested week:

| Fixture order | Order intake (ET) | First receipt (ET) | Selected by |
| --- | --- | --- | --- |
| across-start | Nov 22, 23:59 | Nov 23, 00:01 | Receipt-clock check only |
| across-end | Nov 29, 23:59 | Nov 30, 00:01 | Exact archived SQL only |

**Both queries return one inbound pacs.008.001.08 payment.** Reading the constituent IDs exposes the substitution. The comparison swaps only the time predicate and uses one receipt per order; it is not a replacement for the [independent raw order-level SQL](../payments/01-weekly-swift/raw/order-level-control.sql), which also resolves retries and first eligible events.

## Payments 03 · UTC boundary and full returns

The exact captured PostgreSQL statement was tested against a tiny **additional fixture**, not the lab snapshot. A positive control had a prior OPEN close, reported settlement and one USD 40 partial return for a USD 100 payment. It passed both queries. Separately, the test changed one variable at a time:

| Mutation | Exact archived model SQL | Same query with the ET and partial-only guards |
| --- | --- | --- |
| Return all USD 100 | Includes the order, with 10,000 returned minor units. | No qualifying partial return. |
| Receipt at Nov 1 02:30 UTC (Oct 31 22:30 ET) | Includes the order in November, with 4,000 returned minor units. | No qualifying November return. |

The right-hand query only adds the two tested guards. It is not a replacement for the lab's [independent raw controls](../payments/03-partial-returns/raw/qualified-documents-control.sql), which also reconstruct event lineage.

## CMDB 02 · What happens outside the seeded pairs

The test loaded the five exported evidence tables into temporary PostgreSQL and confirmed the exact [new native-repeat SQL](../native-captures/cmdb/02-reconciliation/model.sql) and [independent control](../cmdb/02-reconciliation/independent-control.sql) agreed with the four recorded groups. With the same SQL and one isolated fixture change at a time:

| Mutation | Exact native-repeat SQL | Independent control |
| --- | --- | --- |
| Make Harbor's second CI inactive | Reports a one-CI group as “more evidence.” | Omits it: no duplicate remains. |
| Move Harbor's second CI to development | Reports both assets as “keep separate.” | Omits it: only one production CI qualifies. |
| Retire the Ledger asset that matches both CIs | Still says “merge candidate.” | “More evidence”; no confirmed in-service match. |
| Assign that registry asset to a different NE | Still says “merge candidate.” | “More evidence”; the registry NE conflicts. |
| Assign that registry asset to a different service | Still says “merge candidate.” | “More evidence”; the registry service conflicts. |

The comparator preserves separate groups for the same hostname under different NEs and fails on an exact duplicate hostname/NE key. Every mutation ran in a separate rolled-back transaction. The baseline was rechecked afterwards. This is a focused set of tests, not an exhaustive proof that the control handles every multi-CI, cut-off or registry-conflict case. The lab's CMDB remains unchanged.

## Reproduce locally

From the repository root, with Python 3.11+ and no model credentials:

```sh
(cd extended && shasum -a 256 -c SHA256SUMS.txt)
python3 extended/cmdb/reproduce/verify-portable.py
scratch=$(mktemp -d)
cp -R extended/payments "$scratch/"
python3 "$scratch/payments/tools/validate-and-render.py"
diff -qr extended/payments "$scratch/payments"
```

The Payments tool runs on exported CSVs and recorded query results. It regenerates derived files, so use a scratch copy. The CMDB portable tool checks SQLite controls, not captured PostgreSQL model execution.

For the eight isolated SQL counterexamples, use Docker with `pgvector/pgvector:0.8.7-pg17` already present locally:

```sh
python3 extended/checks/counterexamples.py
```

This uses a disposable PostgreSQL instance with no network, mounted workspace, live credentials or model calls. It does not modify the labs. The screenshots are native UI evidence for the labels and states shown, not a substitute for these checks.
