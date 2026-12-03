# 02 · Monthly SWIFT and Fedwire audit

## Purpose and result

An audit reviewer needs to reconcile what traversed two external rails with router evidence at a monthly level. They want **counted business payment orders** received/sent, not duplicate documents, total traffic or proof of settlement, across the observable replay window. This is an audit of the activity population and counting rules, not an accounting reconciliation to cash extraction or a bank statement.

The extended synthetic DB covers Oct 19–Dec 2, 2026, inclusive in the reporting timezone `America/New_York`. October and December are **partial coverage**. November is the only full calendar month.

| Coverage | Rail | Received | Sent | Total |
|---|---|---:|---:|---:|
| Oct 19–31 (partial) | Fedwire | 1,125 | 2,171 | 3,296 |
| Oct 19–31 (partial) | SWIFT | 742 | 1,562 | 2,304 |
| Nov 1–30 (full) | Fedwire | 1,972 | 4,367 | 6,339 |
| Nov 1–30 (full) | SWIFT | 1,544 | 3,143 | 4,687 |
| Dec 1–2 (partial) | Fedwire | 226 | 456 | 682 |
| Dec 1–2 (partial) | SWIFT | 140 | 292 | 432 |

**November: 11,026 orders (3,516 received and 7,510 sent).** Full observed period: **17,740** orders. These totals exclude FedNow. The date window is coverage, not a claim every calendar day had activity for each rail. Don't compare edge months with November as if they cover the same duration.

## What was asked

> Reconcile monthly SWIFT and Fedwire payment activity in this synthetic replay, from October 19 through December 2, 2026 inclusive, using America/New_York dates. Use the earliest original network receipt for inbound orders and the first actual network dispatch for outbound orders. Count distinct payment orders, not retries, acknowledgments, status messages or returns. For every calendar month and rail, return the columns month (YYYY-MM), rail, received, sent, total. Include October and December but label them as partial months in the narrative, with November the full month. Do not add subtotal rows to the SQL output.

The archived Workbench capture records [104.85 seconds](raw/live-evidence.json), steps Connecting → Preparing query → Running SQL → Result → Charts → Done, all six result rows, and a [verbatim answer and generated query](raw/model-response.txt). A “Charts” event does not establish that a case-specific chat screenshot exists. This pack does not claim one.

## Method and pitfalls

- Make the two branches independently from the eligible **first event**. Rank or aggregate before applying a bounded window so a replay of a pre-period first event doesn't incorrectly pull the order into the month.
- Use inbound `received_original_payment_messages.captured_at` and outbound `dispatched_original_payment_messages.first_dispatch_at` (or its documented ET date). `payment_orders.received_at` is not the outbound dispatch timestamp. Check the network rail on the event, not an adapter code; SWIFT/Fedwire only.
- Convert the event instant to ET before truncating the date or month, including the DST switch in the observed period. Returning months by session-default UTC can move a late-evening order into the wrong day or month.
- The **generated query** starts with a calendar spine constructed by `generate_series` across the three months and a two-rail dimension. It separately picks minimum event timestamps and groups orders by network/month, then left-joins each branch and zero-fills. That prevents disappearing categories in a sparse month. Public control datasets have all six cells, so a simpler GROUP BY agrees; if a group is empty, retain zero-spine semantics rather than treating missing as zero without confirming coverage.
- The **raw aggregate control** joins `router.orders`, raw receipt/dispatch facts and original message versions. The **scoped control** uses read-only projected views and explicit order/rail/direction consistency. The **fresh row-level control** independently reconstructs the rows with the most relevant IDs and original type. No cross-currency aggregation is attempted.
- Exclude status documents and returns by choosing original value-message branches; there is no reason to join network responses or returns just to count this population.
- Treat partial October/December labels as narrative or coverage metadata, not fake data rows or unlabeled missing dates.

### Counterexample found in the fresh row-level evidence

In these eligible rows **91 sent payments** move months if bucketed by the intake clock instead:

| Rail | Intake month → actual-dispatch month | Orders |
|---|---|---:|
| SWIFT | October → November | 38 |
| Fedwire | October → November | 20 |
| SWIFT | November → December | 15 |
| Fedwire | November → December | 18 |

That is why a naïve “group orders by create date” is not just a cleaner query; it answers a different question. See [all 91 order IDs and event times](raw/cross-month-clock-differences.csv). This counterexample refers to the eligible population in the exported interval and is not a measure of all delayed bank traffic.

## Resources

- [Original raw control SQL](raw/control.sql) / [result](raw/raw-control.csv); [original view control SQL](raw/view.sql) / [result](raw/view-control.csv).
- [Exact model SQL](raw/generated-as-observed.sql) / [re-executed through scoped source permissions](raw/generated-sql-reexecution.csv).
- [17,740 source rows](raw/order-level-control.csv) / [fresh raw SQL](raw/order-level-control.sql) / [daily rail and direction breakdown](raw/daily-rail-control.csv) / [independent aggregate](raw/independent-order-aggregate.csv).
- [Original figure derived from November rows](visuals/november-approved-row-chart.svg) and [new verified chart](visuals/verified-full-month-chart.svg). Neither is a native chat capture.
- [Actual router historical close screen](../app-captures/payments-close-detail.png) is authentic app context. Its figures are not the query's six monthly result rows.

[One-page evidence sheet](visuals/evidence-sheet.html) · [Rendered evidence sheet PNG](visuals/evidence-sheet-reconstructed.png). This is a reconstruction, not a native chat capture.
