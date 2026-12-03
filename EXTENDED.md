# Extended evidence — NVIDIA Auto Ontology in Practice

This extended edition contains the detailed method, queries, checks, source data, and visuals behind both synthetic labs. It complements the [short case study](README.md); it does not replace it.

| Evidence | What is here |
| --- | --- |
| Payments Router | Three original model runs with generated SQL, independent controls and fresh read-only re-execution. |
| CMDB Registry | Inventory and reconciliation model runs, a control-only replacement fixture, plus a recovery appendix. |
| Architecture | Physical databases, the approved ontology sources, and the separate catalog database. |
| Artifacts | [Evidence index](extended/README.md) · [Schema](extended/schema/) · [Payments](extended/payments/) · [CMDB](extended/cmdb/) · [File checksums](extended/SHA256SUMS.txt) |

[Payments capture provenance](extended/native-captures/payments/CAPTURES.md) · [CMDB capture provenance](extended/native-captures/cmdb/CAPTURES.md) · [Independent verification, counterexamples and reproduction commands](extended/checks/README.md)

## Screenshot guide

| Case | Live status | Generated SQL | Answer / visual output |
| --- | --- | --- | --- |
| Payments 01 · Weekly SWIFT | [Original processing + SQL](extended/native-captures/payments/01-weekly-swift/02-progress-and-sql.png) | [Native close-up](extended/native-captures/payments/01-weekly-swift/04-sql-detail.png) · [Copyable SQL](extended/payments/01-weekly-swift/raw/generated-as-observed.sql) | [Original table and chart](extended/native-captures/payments/01-weekly-swift/03-answer-and-chart.png) |
| Payments 02 · Monthly audit | [New run; same question](extended/native-captures/payments/02-monthly-volume/01-prompt-and-preparing.png) | [Archived native close-up](extended/native-captures/payments/02-monthly-volume/archived-native-sql-detail.png) · [Copyable SQL](extended/payments/02-monthly-audit/raw/generated-as-observed.sql) | [Archived six-row answer](extended/native-captures/payments/02-monthly-volume/archived-native-answer-and-result.png) · [Chart from verified rows](extended/payments/02-monthly-audit/visuals/verified-full-month-chart.svg) |
| Payments 03 · Partial returns | Original live frame not retained | [Archived native close-up](extended/native-captures/payments/03-partial-returns/archived-native-sql-detail.png) · [Copyable SQL](extended/payments/03-partial-returns/raw/generated-as-observed.sql) | [Archived answer](extended/native-captures/payments/03-partial-returns/archived-native-answer-and-result.png) · [Amount columns](extended/native-captures/payments/03-partial-returns/archived-native-results-amounts.png) |
| CMDB 01 · Service inventory | [Native repeat](extended/native-captures/cmdb/01-inventory/01-live-progress-detail.png) | [Native close-up](extended/native-captures/cmdb/01-inventory/03-result-with-sql-detail.png) · [Copyable SQL](extended/native-captures/cmdb/01-inventory/model.sql) | [Native repeat: 42 instances](extended/native-captures/cmdb/01-inventory/04-final-results.png) |
| CMDB 02 · Reconciliation | [Native repeat](extended/native-captures/cmdb/02-reconciliation/01-live-progress-detail.png) | [Native close-up](extended/native-captures/cmdb/02-reconciliation/03-result-with-sql-detail.png) · [Copyable SQL](extended/native-captures/cmdb/02-reconciliation/model.sql) | [Native repeat: four groups](extended/native-captures/cmdb/02-reconciliation/04-final-results-detail.png) · [Full dispositions in CSV](extended/cmdb/02-reconciliation/control-result.csv) |
| CMDB 03 · Replacement vs. identity split | No model run; independent control only | [Copyable SQLite control](extended/cmdb/03-replacement-control/independent-control.sqlite.sql) | [Control diagram](extended/cmdb/visuals/03-replacement.svg) · [Control rows](extended/cmdb/03-replacement-control/reproduced-control.csv) |
| CMDB appendix · Recovery | Completed captures only | [Native SQL crop](extended/cmdb/screenshots/recovery-attempt-3-sql.png) · [Copyable SQL](extended/cmdb/appendix-recovery/auto-ontology-attempt-3.postgresql.sql) | [Original table and chart](extended/cmdb/screenshots/recovery-attempt-3-native-thread.png) |

**See the mock apps:** [Payments queue monitor](extended/payments/app-captures/payment-router-monitor.png) · [Payments replay](extended/payments/app-captures/payment-router-replay.png) · [CMDB machine inventory](extended/cmdb/screenshots/cmdb-inventory.png) · [CMDB Analyst Desk](extended/cmdb/screenshots/cmdb-analyst-desk.png). These screens show the working labs, not the outcome of the queries above.

## What the double-check established

Five saved model SQL statements re-executed under the relevant PostgreSQL reader roles and matched the archived result rows (CMDB reconciliation compared keys, counts and dispositions). Independent raw Payments SQL also reproduced the exact published lineage extracts: **1,059 weekly orders**, **17,740 monthly orders** and **four qualifying return documents**. The separate CMDB replacement example is still control-only. No model was called for this double-check.

Matching one fixture is not the same as matching the requested logic. A disposable PostgreSQL test proved **eight counterexamples**: five for the new CMDB reconciliation SQL, two for Payments partial returns, and one in the week boundary for SWIFT. The SWIFT boundary test even returned an identical aggregate for the wrong order. These are intentionally changed or added inputs, not new findings in either lab. [See observed failures and reproduction steps](extended/checks/README.md).

## Database architecture

![Physical databases, scoped query sources, and the NVIDIA Auto Ontology catalog](extended/diagrams/architecture-databases.svg)

**How to read the evidence.** Some screenshots are original native chat captures. Others show the mock applications or are explicitly labeled reconstructions from validated rows. A reconstruction is not proof of a UI execution. Each model case now has expanded-SQL and result evidence in the native chat. Live processing screenshots are labeled separately from archived answers; no live progress screenshot exists for the original partial returns run. The advanced CMDB replacement case is an independent control, not a model success. All operational records here are synthetic. Tokens, runtime configuration and conversation identifiers were excluded from the repository export.


---

## Payments 01 · Weekly SWIFT by family

[Open the local evidence and source files](extended/payments/01-weekly-swift/README.md).

### Native Auto Ontology walkthrough

Both were captured in the original native chat session. The progress screen shows the application’s status and the SQL it had produced, not a reconstructed thought transcript.

**01 · Processing with SQL already visible**

![01 · Processing with SQL already visible](extended/native-captures/payments/01-weekly-swift/02-progress-and-sql.png)

**02 · Answer, table and chart**

![02 · Answer, table and chart](extended/native-captures/payments/01-weekly-swift/03-answer-and-chart.png)

[Full SQL crop](extended/native-captures/payments/01-weekly-swift/04-sql-detail.png)



![Payments 01 · Weekly SWIFT by family](extended/payments/01-weekly-swift/visuals/swift-weekly-results.png)

**Use case.** Operations wants an executive volume chart for the most recent complete requested week: the number of business payments actually received/sent over SWIFT, separated by family. Not a monetary total, payment status chart, or all message traffic.

### Origin of the result

Exact original question in [payments-9.json](extended/payments/01-weekly-swift/raw/payments-9.json):

> How many SWIFT payments did we receive and send by type, Nov 23–29, 2026? Count each payment once. Give me one row per type and direction with a single count, then chart received vs. sent.

The Native NVIDIA Auto Ontology thread's artifact reports **80.394 s** end-to-end and stages `react_sql_agent` and `format_and_respond`. The event labels include step / SQL / result / chart. These are run observations rather than a general performance claim. The saved conversation JSON has the generated query and chart payload. [payments-8.json](extended/payments/01-weekly-swift/raw/payments-8.json) is a separate same-prompt run kept as alternative evidence, not averaged or merged.

| Base family | Original version observed | Received | Sent | Total |
|---|---|---:|---:|---:|
| pacs.008 | pacs.008.001.08 | 292 | 517 | 809 |
| pacs.009 | pacs.009.001.08 | 53 | 197 | 250 |
| Total | | 345 | 714 | 1,059 |

Only those original family/version pairs exist in the scoped rows; the result is not a list of all real network capabilities. Grouping by family is a deterministic editorial transform on four versioned rows, not what the generated query itself returned.

### What to join, and why

1. Define eligibility: verified original value message in the replay, SWIFT only. No status messages, ACKs, returns or unreleased submission offers. The curated views limit original messages to the selected pacs.008 and pacs.009 profiles in this lab. That explicit allowlist must be reviewed if onboarding new original payment types.
2. Inbound: match `router.orders.id` to `router.receive_messages.order_id`. Match the receipt's `message_sequence` to the envelope row and require initial version 1. Sort per order/rail by captured timestamp, sequence and version, and keep the earliest eligible receipt. Assign reporting date from `captured_at AT TIME ZONE 'America/New_York'`.
3. Outbound: match an actual `dispatch_attempts` row on the appropriate rail; follow `message_version_id` back to the dispatched message; the initial instruction or received-message view cannot tell you which outgoing message was actually sent. Keep first dispatch by timestamp and attempt ID.
4. Deduplicate before grouping, split directions, then group by versioned type. For presentation regex/field-split maps the version to `pacs.NNN`; this pack uses the first two dot-delimited components, not a string prefix truncation that might misclassify new types. Week bounds are half-open `[2026-11-23,2026-11-30)`, in ET.
5. Validate direction/family separately. An incorrectly joined inbound-only model can still return plausible inbound totals but miss all outbound. The independent controls preserve the whole set of order IDs.

### Audit of the model query, not just its numbers

The [generated SQL](extended/payments/01-weekly-swift/raw/generated-as-observed.sql) keys inbound to `payment_orders.received_date_et`, not the more exact `received_original_payment_messages.captured_at`. Both clocks happened to fall on the same day for every inbound order in the tested slice, with **zero membership differences**. The raw SQL's broader guard retains an order if it belongs to the week under either clock, so excluded edge cases cannot disappear before the comparison. The apparent correctness is sample-specific; production code should use the receipt clock expressly. Outbound uses the view's first dispatch day. The generated query uses `UNION` and then `COUNT(DISTINCT order_id)`; a disjoint, unique per-direction source makes `UNION ALL` more direct in a fixed control. Neither approach must deduplicate on amount or message text.

**Boundary check:** the [two-order PostgreSQL fixture](extended/checks/README.md#payments-01--same-total-different-order) holds the aggregate at one received payment, but the model and the receipt-clock control select different IDs. This does not change the archived week. It shows why an audit needs order-level lineage as well as matching totals.

**Verification:** four rows matched across the archived capture, re-executed model SQL under the scoped role, and an independent raw event-to-order reconstruction. The 1,059 lineage rows include timestamps, original types, internal IDs, message version IDs and dispatch keys; there is no payload XML or private data.

### Original screen captures and plot

- [Final answer, table and chart](extended/payments/01-weekly-swift/visuals/swift-weekly-results.png) · [SQL opened during the run](extended/payments/01-weekly-swift/visuals/swift-weekly-sql.png). These are preserved native UI captures.
- [Original thread capture](extended/payments/01-weekly-swift/visuals/payments-9-native-thread.png) · [Original live capture](extended/payments/01-weekly-swift/visuals/payments-9-native-live.png). Same run evidence, additional framing, not distinct experiments.
- [New chart, reproduced from the verified rows](extended/payments/01-weekly-swift/visuals/verified-family-chart.svg), not a UI capture.
- [Versioned observed rows](extended/payments/01-weekly-swift/raw/versioned-result-rows.csv) · [family pivot](extended/payments/01-weekly-swift/raw/family-pivot.csv) · [day/family detail](extended/payments/01-weekly-swift/raw/daily-family-control.csv) · [1,059 source-lineage rows](extended/payments/01-weekly-swift/raw/order-level-control.csv) · [independent SQL](extended/payments/01-weekly-swift/raw/order-level-control.sql) · [same generated SQL re-executed](extended/payments/01-weekly-swift/raw/generated-sql-reexecution.csv).

[One-page evidence sheet](extended/payments/01-weekly-swift/visuals/evidence-sheet.html) · [Rendered evidence sheet PNG](extended/payments/01-weekly-swift/visuals/evidence-sheet-reconstructed.png). This is a reconstruction, not a native chat capture.


---

## Payments 02 · Monthly SWIFT and Fedwire audit

[Open the local evidence and source files](extended/payments/02-monthly-audit/README.md).

### Native Auto Ontology walkthrough

The first image is from a fresh capture; the other two display the original run’s archived conversation in NVIDIA Auto Ontology. They are not presented as frames from the same execution.

**01 · New repeat: original question submitted and query preparation displayed**

![01 · New repeat: original question submitted and query preparation displayed](extended/native-captures/payments/02-monthly-volume/01-prompt-and-preparing.png)

**02 · Original run: stored response re-opened with SQL expanded**

![02 · Original run: stored response re-opened with SQL expanded](extended/native-captures/payments/02-monthly-volume/archived-native-sql-detail.png)

**03 · Original run: stored answer and returned table**

![03 · Original run: stored answer and returned table](extended/native-captures/payments/02-monthly-volume/archived-native-answer-and-result.png)

[Original answer and expanded SQL together](extended/native-captures/payments/02-monthly-volume/archived-native-answer-with-sql.png)



![Payments 02 · Monthly SWIFT and Fedwire audit](extended/payments/02-monthly-audit/visuals/november-approved-row-chart.svg)

### Purpose and result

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

### What was asked

> Reconcile monthly SWIFT and Fedwire payment activity in this synthetic replay, from October 19 through December 2, 2026 inclusive, using America/New_York dates. Use the earliest original network receipt for inbound orders and the first actual network dispatch for outbound orders. Count distinct payment orders, not retries, acknowledgments, status messages or returns. For every calendar month and rail, return the columns month (YYYY-MM), rail, received, sent, total. Include October and December but label them as partial months in the narrative, with November the full month. Do not add subtotal rows to the SQL output.

The archived Workbench capture records [104.85 seconds](extended/payments/02-monthly-audit/raw/live-evidence.json), steps Connecting → Preparing query → Running SQL → Result → Charts → Done, all six result rows, and a [verbatim answer and generated query](extended/payments/02-monthly-audit/raw/model-response.txt). A “Charts” event does not establish that a case-specific chat screenshot exists. This pack does not claim one.

### Method and pitfalls

- Make the two branches independently from the eligible **first event**. Rank or aggregate before applying a bounded window so a replay of a pre-period first event doesn't incorrectly pull the order into the month.
- Use inbound `received_original_payment_messages.captured_at` and outbound `dispatched_original_payment_messages.first_dispatch_at` (or its documented ET date). `payment_orders.received_at` is not the outbound dispatch timestamp. Check the network rail on the event, not an adapter code; SWIFT/Fedwire only.
- Convert the event instant to ET before truncating the date or month, including the DST switch in the observed period. Returning months by session-default UTC can move a late-evening order into the wrong day or month.
- The **generated query** starts with a calendar spine constructed by `generate_series` across the three months and a two-rail dimension. It separately picks minimum event timestamps and groups orders by network/month, then left-joins each branch and zero-fills. That prevents disappearing categories in a sparse month. Public control datasets have all six cells, so a simpler GROUP BY agrees; if a group is empty, retain zero-spine semantics rather than treating missing as zero without confirming coverage.
- The **raw aggregate control** joins `router.orders`, raw receipt/dispatch facts and original message versions. The **scoped control** uses read-only projected views and explicit order/rail/direction consistency. The **fresh row-level control** independently reconstructs the rows with the most relevant IDs and original type. No cross-currency aggregation is attempted.
- Exclude status documents and returns by choosing original value-message branches; there is no reason to join network responses or returns just to count this population.
- Treat partial October/December labels as narrative or coverage metadata, not fake data rows or unlabeled missing dates.

#### Counterexample found in the fresh row-level evidence

In these eligible rows **91 sent payments** move months if bucketed by the intake clock instead:

| Rail | Intake month → actual-dispatch month | Orders |
|---|---|---:|
| SWIFT | October → November | 38 |
| Fedwire | October → November | 20 |
| SWIFT | November → December | 15 |
| Fedwire | November → December | 18 |

That is why a naïve “group orders by create date” is not just a cleaner query; it answers a different question. See [all 91 order IDs and event times](extended/payments/02-monthly-audit/raw/cross-month-clock-differences.csv). This counterexample refers to the eligible population in the exported interval and is not a measure of all delayed bank traffic.

### Resources

- [Original raw control SQL](extended/payments/02-monthly-audit/raw/control.sql) / [result](extended/payments/02-monthly-audit/raw/raw-control.csv); [original view control SQL](extended/payments/02-monthly-audit/raw/view.sql) / [result](extended/payments/02-monthly-audit/raw/view-control.csv).
- [Exact model SQL](extended/payments/02-monthly-audit/raw/generated-as-observed.sql) / [re-executed through scoped source permissions](extended/payments/02-monthly-audit/raw/generated-sql-reexecution.csv).
- [17,740 source rows](extended/payments/02-monthly-audit/raw/order-level-control.csv) / [fresh raw SQL](extended/payments/02-monthly-audit/raw/order-level-control.sql) / [daily rail and direction breakdown](extended/payments/02-monthly-audit/raw/daily-rail-control.csv) / [independent aggregate](extended/payments/02-monthly-audit/raw/independent-order-aggregate.csv).
- [Original figure derived from November rows](extended/payments/02-monthly-audit/visuals/november-approved-row-chart.svg) and [new verified chart](extended/payments/02-monthly-audit/visuals/verified-full-month-chart.svg). Neither is a native chat capture.
- [Actual router historical close screen](extended/payments/app-captures/payments-close-detail.png) is authentic app context. Its figures are not the query's six monthly result rows.

[One-page evidence sheet](extended/payments/02-monthly-audit/visuals/evidence-sheet.html) · [Rendered evidence sheet PNG](extended/payments/02-monthly-audit/visuals/evidence-sheet-reconstructed.png). This is a reconstruction, not a native chat capture.


---

## Payments 03 · Partial returns after settlement

[Open the local evidence and source files](extended/payments/03-partial-returns/README.md).

### Native Auto Ontology walkthrough

The historical response and SQL could be opened in the native chat. The original transient “preparing query” screen was not retained; the short QA source is no longer registered in this chat, so this is not a fresh run on a different database.

**01 · Original run: SQL in the archived native chat**

![01 · Original run: SQL in the archived native chat](extended/native-captures/payments/03-partial-returns/archived-native-sql-detail.png)

**02 · Original run: answer and two validated rows**

![02 · Original run: answer and two validated rows](extended/native-captures/payments/03-partial-returns/archived-native-answer-and-result.png)

[Original answer and expanded SQL together](extended/native-captures/payments/03-partial-returns/archived-native-answer-with-sql.png) · [Full amount columns](extended/native-captures/payments/03-partial-returns/archived-native-results-amounts.png)



![Payments 03 · Partial returns after settlement](extended/payments/03-partial-returns/visuals/payment-return-amount-bridge.svg)

### Operations question

An analyst reviewing past open queues notices that orders eventually dispatched and then had some principal returned. Identify orders for which all three statements can be proven on historical evidence: the order was open on at least one prior close, its qualifying dispatch had a first business response of `SETTLEMENT_REPORTED`, and return documents arrived after that exact response. This is not a generic RETURNED current state lookup and not a settlement ledger investigation.

This run used the older, isolated synthetic QA replay, not the expanded monthly data from cases 01–02. Its schema could safely expose the exact dispatch response attributes without exposing raw tables. [Original exact question, response, SQL and SSE summary](extended/payments/03-partial-returns/raw/02-returns-sse.json), retained in original language and field order.

| Currency | Earlier open closes | Return docs | Principal | Returned | Not returned |
|---|---:|---:|---:|---:|---:|
| USD | 2 | 2 | 1,470.31 | 980.20 | 490.11 |
| EUR | 1 | 2 | 1,280.00 | 853.32 | 426.68 |

The difference is **principal not covered by the qualifying documents**, not independently verified funds still outstanding or customer balance. Both payments were about two thirds returned. Never combine currencies or sum amounts after attaching repeating close snapshots.

### The five logical relations

1. **`payment_returns`/raw `router.payment_returns`:** grain return document. Keep exact return ID, order, currency, dispatch key, receipt instant, amount and reason code. Validate raw return ID uniqueness before summing.
2. **`network_dispatches` / raw `dispatch_attempts`:** network attempt. Join by *both* order and dispatch identity in the model and control, not just order. Two different network attempts may have different replies. No future or unmatched dispatch qualifies.
3. **First business response / raw `network_responses`:** for the exact dispatch order by recorded timestamp then response ID and select the earliest **business** response (not transport ACK). Require status `SETTLEMENT_REPORTED`; require strict time order. A later settlement response following an initial `ACCEPTED` is a different population under this question as written, even if finance might want that population too.
4. **`order_closing_snapshots` linked to `daily_closings`:** use `report_at` as an instant and `close_state='OPEN'`, counting distinct business days strictly before the earliest qualifying dispatch. Counting a current order state or comparing string dates is not equivalent. Keep one per-order count after grouping.
5. **`payment_orders` / raw `orders`:** retrieve order control number, currency, rail, and original principal. Enforce currency match and separate grouping. A full return is not partial: the stricter report additionally requires (0 < total qualifying return < principal).

### Example timeline · source instants in UTC

- **USD** `P20261126031737-002811`: OPEN on business dates Nov 25 and 26; dispatched Nov 27 14:00:04.473Z; first business settlement reported 14:00:08.456Z; two AC04 documents arrived 14:04:34.354Z and 14:22:51.233Z. Each returned 49,010 minor units. Total `98,020 < 147,031`; difference 49,011.
- **EUR** `P20261126170636-003135`: OPEN on business date Nov 26; dispatched Nov 27 14:00:05.685Z; first business settlement reported 14:00:07.350Z; two AC04 documents arrived 14:17:57.657Z and 14:22:33.115Z. Each returned 42,666 minor units. Total `85,332 < 128,000`; difference 42,668.
- **Read the close clock carefully.** Business date Nov 26 used a 2026-11-27 04:59:59.999Z report cutoff: it is a Nov 26 ET close, not a Nov 27 ET report day.

### The hard part: two independent one-to-many grains

Joining return documents to prior close rows directly creates a Cartesian multiplicity per order. The USD payment has 2 returns × 2 prior closes = 4 joined edges; naïvely summing would yield `196,040` minor units, above its principal. `COUNT(DISTINCT return_id)` alone does not repair that incorrect sum. First aggregate the qualifying returns to one row per order/currency (while retaining earliest qualifying dispatch), independently count prior closes, then join the one-row-per-order/currency results. The strict row-level evidence is kept at return-document grain and carries open dates as traceability arrays; do not sum its repeated `total_returned_minor_units` across rows.

### What actually passed and residual weaknesses

- Original model run: **163.63 s**, two rows, **14/14 values** matched the source-table reference. The archives include SQL, question and status events; those do not expose private model reasoning.
- Verbatim model SQL was executed again as the QA reader and still matched. The **new independent check** also uses America/New_York November bounds and enforces partial-only amounts; the four documents/two orders are unchanged.
- Original model SQL uses UTC November limits, not the wider solution's ET reporting calendar; those particular four Nov 27 receipts were not near a boundary. The model query also doesn't have an explicit predicate rejecting full returns after aggregation. It returned two partials on this QA replay, but the original query is not a general-purpose “partial returns only” standard. Use the strict predicate for real reporting.
- The source-row validation checks instants and document uniqueness, not production settlement, P&L, customer credits, or whether the rail accepted a final external reversal.
- The completed native thread and expanded SQL were recovered and are pictured above. What was not retained is an **in-progress** frame from that original run. The short QA source is not registered in the current native catalog; reproducing on the monthly replay would change the population.
- The [isolated counterexamples](extended/checks/README.md#payments-03--utc-boundary-and-full-returns) reproduced both SQL limitations: a full return was included, and a November UTC receipt in October Eastern Time was included. Neither was present in the original four-document result.

### Resources

- [Source return documents with dispatch, response, and prior closing instants](extended/payments/03-partial-returns/raw/qualified-documents-control.csv) · [strict independent raw SQL](extended/payments/03-partial-returns/raw/qualified-documents-control.sql) · [one-row-per-order verification](extended/payments/03-partial-returns/raw/independent-order-aggregate.csv) · [amount bridge and ratios](extended/payments/03-partial-returns/raw/amount-bridge.csv).
- [Exact generated SQL](extended/payments/03-partial-returns/raw/generated-as-observed.sql) · [fresh scoped re-execution](extended/payments/03-partial-returns/raw/generated-sql-reexecution.csv) · [archived scoped SQL](extended/payments/03-partial-returns/raw/02-returns-view-control.sql) · [archived raw source controls](extended/payments/03-partial-returns/raw/raw-controls.sql). The latter has two case exports (prior carryover followed by returns), so the bundled output is not a single regular CSV table.
- [Schematic chronology](extended/payments/03-partial-returns/visuals/qualified-return-event-order.svg) · [returned vs. not-returned principal](extended/payments/03-partial-returns/visuals/payment-return-amount-bridge.svg). Both intentionally labelled as reconstructed; do not combine currency amounts. Chronology spacing shows sequence, not elapsed time.

[One-page evidence sheet](extended/payments/03-partial-returns/visuals/evidence-sheet.html) · [Rendered evidence sheet PNG](extended/payments/03-partial-returns/visuals/evidence-sheet-reconstructed.png). This is a reconstruction, not a native chat capture.


---

## CMDB 01 · Counting service instances

[Open the local evidence and source files](extended/cmdb/01-inventory/README.md).

### Native Auto Ontology walkthrough

This is a new native capture using the original case question, not a screenshot of the older API-only run. The control and the repeat both returned 42 deployments.

**01 · New native run: original question and live processing**

![01 · New native run: original question and live processing](extended/native-captures/cmdb/01-inventory/01-live-progress-detail.png)

**02 · New native run: expanded SQL**

![02 · New native run: expanded SQL](extended/native-captures/cmdb/01-inventory/03-result-with-sql-detail.png)

**03 · New native run: final result**

![03 · New native run: final result](extended/native-captures/cmdb/01-inventory/04-final-results.png)

[Full SQL from this repeat](extended/native-captures/cmdb/01-inventory/model.sql) · [Structured run output](extended/native-captures/cmdb/01-inventory/run.json)



![CMDB 01 · Counting service instances](extended/cmdb/visuals/01-inventory.svg)

**Question sent:** Using only the synthetic CMDB v5 source, how many service instances are present in the snapshot? Include all environments and states. Return one row with a column named total_services.

**Answer:** 42. An intentionally easy calibration against a single relation, not evidence of an advantage on complex joins.

### Data and result granularity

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

### What Auto Ontology actually did

1. Received the scoped natural-language question. The output schema requested one alias, `total_services`.
2. The SQL-agent timeline started at 0.30 s, finished at 10.77 s and passed to `format_and_respond`; the saved record contains no errors.
3. It emitted `SELECT COUNT(*) AS total_services FROM ontology_cmdb.services` and returned the expected single row.
4. The file `independent-control.sqlite.sql` rechecks the same unit directly on the synthetic snapshot. The control script compares exact rows; the breakdown supplies another counting path. None of this measures analyst time saved.

#### Artifacts

- [Actual model answer, exact question, SQL, stages and timing](extended/cmdb/01-inventory/isolated-model-run.json) · [Generated PostgreSQL](extended/cmdb/01-inventory/model-generated.postgresql.sql)
- [Independent SQL](extended/cmdb/01-inventory/independent-control.sqlite.sql) · [Control row](extended/cmdb/01-inventory/control-result.csv) · [42 individual instances](extended/cmdb/01-inventory/service-instances.csv) · [Environment and status breakdown](extended/cmdb/01-inventory/breakdown-by-environment-and-state.csv) · [Counting units compared](extended/cmdb/01-inventory/counting-units.csv)
- [Service inventory screenshot](extended/cmdb/screenshots/cmdb-services.png) · [Standalone chart built from the rows](extended/cmdb/visuals/01-inventory.svg). There is no saved native chat screen for this exact count; the JSON is the direct model record.


---

## CMDB 02 · Reconciliation and apparent duplicates

[Open the local evidence and source files](extended/cmdb/02-reconciliation/README.md).

### Native Auto Ontology walkthrough

This repeat used the exact clarified prompt from the archived study. All four group keys and disposition prefixes matched the control. This does not replace the first valid attempt, which classified only three of four correctly.

**01 · New native run: original question and live processing**

![01 · New native run: original question and live processing](extended/native-captures/cmdb/02-reconciliation/01-live-progress-detail.png)

**02 · New native run: expanded SQL**

![02 · New native run: expanded SQL](extended/native-captures/cmdb/02-reconciliation/03-result-with-sql-detail.png)

**03 · New native run: four final decisions**

![03 · New native run: four final decisions](extended/native-captures/cmdb/02-reconciliation/04-final-results-detail.png)

[Full SQL from this repeat](extended/native-captures/cmdb/02-reconciliation/model.sql) · [Structured run output](extended/native-captures/cmdb/02-reconciliation/run.json)



![CMDB 02 · Reconciliation and apparent duplicates](extended/cmdb/visuals/02-reconciliation.svg)

**Decision:** keep both records, treat the pair as a merge candidate, review reconciliation, or obtain missing evidence. Nothing is merged by this case.

### Exact entity and grain

A candidate group is a hostname + internal network-element identifier pair on active production *published* images at 2026-12-02 12:00 UTC. A published image describes a CI at a time; it is not an equipment unique identifier. The raw scanner knows manufacturer, serial, record key and firmware; it does not author the internal NE or lifecycle. A registry lookup must establish the separate physical grain.

1. `published_ci_images(ci_id,published_at)` → `cis(id)`: get production/active scope and service; retain the latest image of each CI at/before cutoff (not the latest across the entire hostname).
2. Join `selected_event_id` to `ci_reconciliation_events.event_id` **and** guard that the event belongs to the same CI. That event tells you which observation actually contributed to the published value.
3. Join `observation_id` to `source_asset_observations.observation_id`. Keep both source ID and source key: equal local keys from different sources are not automatically the same observation lineage.
4. Left join physical registry on scanner manufacturer + serial, constrain to in-service equipment for the published NE and the CI service in the deterministic comparison. Never turn the left join into an inner join by filtering the registry in the outer WHERE; unresolved evidence must remain visible. A blank serial is not a wildcard.
5. Group by hostname/NE; distinguish **distinct matched assets** from **CIs with a match**, then consider firmware/id change and missing evidence. Compare only duplicate candidates with more than one distinct CI in the deterministic control.

| Group | CI ↔ selected source observation | Physical evidence | Disposition |
| --- | --- | --- | --- |
| Harbor / SIM-NE-370 | A17→q71 (scan-041); A18→q72 (scan-042); both published Dec 1 09:10 UTC | TC-91-A→sim-inv-901 in slot A; TC-91-B→sim-inv-902 in slot B | Keep separate: two controllers. |
| Ledger / SIM-NE-421 | B21→q73 (Discovery scan-088); B22→q74 (inventory inv-903); both published Dec 1 09:10 UTC | Each CI resolves to TC-92-A→sim-inv-903. Two matched CIs, one matched asset. | Merge candidate, with analyst approval. |
| Reserve / SIM-NE-651 | D58→q77 Dec 1; D59→q78 Dec 2; additional unresolved q79 has no published CI | Known TC-94-A→sim-inv-905; second serial is NULL. q79 does not add another CI. | More evidence; one matched CI plus one unknown is not equivalent to Ledger. |
| Shield / SIM-NE-592 | C36→q75, C37→q76; same Discovery source key scan-094, one day apart | TC-93-A→sim-inv-904 both times; firmware 7.9→8.1; new event used hostname fallback. | Review why identity split; do not label it a hardware swap. |

The ordering of dispositions matters: firmware split is called out first, unresolved registry evidence is not a merge, distinct controllers remain separate. If new results have more than two CIs, ambiguous serials, conflicting sources, or inconsistent timing/lifecycle, treat them as investigation candidates. These fixtures are recorded outcomes rather than a general-purpose reconciliation engine.

### Model attempts and why the SQL differed

- **Stale catalog** ([record](extended/cmdb/02-reconciliation/omni-live.json)): no usable SQL. Do not turn this into an accuracy score or a zero-anomaly result.
- **Refreshed blind test** ([record](extended/cmdb/02-reconciliation/omni-refreshed-live.json), [SQL](extended/cmdb/02-reconciliation/omni-refreshed-live.postgresql.sql)), **75.2 s**: all four groups and asset counts matched; 3/4 dispositions. It sent every `assets < ci_count` case into “more evidence”, then tested the *same* condition in the next branch, making “merge candidate” unreachable. That wrongly tied Ledger with Reserve. This is SQL logic failure, not a lack of permission.
- **Intermediate guidance** ([record](extended/cmdb/02-reconciliation/omni-guided-live.json), [SQL](extended/cmdb/02-reconciliation/omni-guided-live.postgresql.sql)), **136.2 s**: returned zero rows with an invented class value `storage`; the actual code is `store`. Treating the text result as a negative finding would be incorrect.
- **Clarified prompt** ([record](extended/cmdb/02-reconciliation/omni-precision-live.json), [SQL](extended/cmdb/02-reconciliation/omni-precision-live.postgresql.sql)), **46.1 s**: latest active images and a real per-CI match count; 4/4 group dispositions agreed with the control. The user question clarified scope and not to invent a class filter; it did not give expected answer data, SQL, or the adjudication table.
- **Still not equivalent to the control:** the clarified SQL joins registry on manufacturer/serial but does not enforce in-service, NE and service consistency; no HAVING clause limits results to duplicate groups; its firmware lookaround is wider than the group. Both queries should be reviewed for ambiguity, source-event chronology, missing selected events and more than two CIs before adapting to larger inventory.

**New native repeat on a wider input.** Its 4/4 baseline is valid, but [five PostgreSQL counterexamples](extended/checks/README.md#cmdb-02--what-happens-outside-the-seeded-pairs) show why that exact generated query is unsafe for unsupervised action: it can emit a singleton or a non-production group, or recommend a merge using registry evidence for equipment that is retired, assigned to another NE, or registered to another service. These findings refer to the **new native repeat's** SQL; the earlier clarified run remains separately archived.

### Raw materials

[Attempt comparison](extended/cmdb/02-reconciliation/attempt-comparison.csv) · [Independent control SQL](extended/cmdb/02-reconciliation/independent-control.sql) · [Control rows](extended/cmdb/02-reconciliation/control-result.csv) · [CI records](extended/cmdb/02-reconciliation/configuration-items.csv) · [Published images](extended/cmdb/02-reconciliation/published-images.csv) · [Raw source observations](extended/cmdb/02-reconciliation/source-observations.csv) · [Reconciliation events](extended/cmdb/02-reconciliation/reconciliation-events.csv) · [Physical registry rows](extended/cmdb/02-reconciliation/registry-assets.csv)

[Mock app: source precedence](extended/cmdb/screenshots/cmdb-source-precedence.png) and [Analyst Desk](extended/cmdb/screenshots/cmdb-analyst-desk.png) show the kind of evidence maintained by the Registry, not the four-group model run. No exact-run chat screenshot was located; the four original JSON records and generated SQL are direct evidence. [Decision strip](extended/cmdb/visuals/02-reconciliation.svg) is an explanatory graphic.


---

## CMDB 03 · Replacement or identity split?

[Open the local evidence and source files](extended/cmdb/03-replacement-control/README.md).


![CMDB 03 · Replacement or identity split?](extended/cmdb/visuals/03-replacement.svg)

**Control only.** The two comparisons below were reproduced with deterministic SQLite SQL. No Auto Ontology run, chat screenshot, model latency or performance claim exists for this isolated fixture. Forge was not published to the shared registry or its PostgreSQL catalog.

### Question and expected operational action

> Two storage controllers have new CI identities but kept their hostname, network element and slot. Which was a real hardware replacement and which is an identity split? Follow discovery, physical registry, lifecycle and completed changes as of December 2, 2026 at noon UTC. Preserve the physical history and flag cases without enough evidence.

Do not merge by hostname, NE, slot, or the fact that the current CI has a newly created identity. An authorized change ticket is also insufficient unless it actually completed at the right time and the expected removed/installed units have corroborating lifecycle events.

### Reconstructing the two evidence chains

| Timestamp UTC | Forge | Shield |
| --- | --- | --- |
| Earlier observation | Dec 1 21:00: `scan-152`, TC-95-OLD, fw 8.1, RID-F91 | Dec 1 09:00: `scan-094`, TC-93-A, fw 7.9, RID-C36 |
| Change record | Dec 2 08:15: completed SIM-CHG-232: sim-inv-911 → sim-inv-912 | No supporting hardware change. |
| Lifecycle | Dec 2 08:15: sim-inv-911 retired and sim-inv-912 in service; same NE/slot/service | Same sim-inv-904; no replacement lifecycle transition. |
| Later observation | Dec 2 08:35: `scan-152`, TC-95-NEW, fw 8.1, RID-F92 | Dec 2 09:00: `scan-094`, TC-93-A, fw 8.1, RID-C37 (hostname fallback). |
| Interpretation | Verified replacement; preserve both histories. | Same hardware; review reconciliation and its fallback method. |

### Seven tables, two branches

1. Build lineage: `published_ci_images` → `cis` → `ci_reconciliation_events` → `source_asset_observations`; enrich from `physical_asset_registry` on manufacturer, serial, NE and service. Bound observations by capture ≤ decision ≤ publication ≤ cutoff.
2. Self-join consecutive captures for the same source/record key and equivalent hostname/NE/service/slot that changed both CI and identity. An anti-join passes only captures without a middle observation on that source key.
3. Match `equipment_changes` by service, NE, slot, exact old/new asset IDs, completed status, and effective time strictly after the earlier capture and at/before the next capture.
4. Join `asset_lifecycle_events` twice: old unit retired and new unit in service for the same change and timestamp. Present the logical action, do not mutate anything.
5. A different asset plus the corroborating change and lifecycle classifies as verified replacement. An identical asset and serial with firmware change and hostname fallback classifies as an identity split. Otherwise report insufficient evidence. The modeled comparison is deliberately limited to comparable known-slot pairs, not a universal inventory detector.

### Negative controls

- Change planning only → **insufficient evidence**.
- Completed change outside the observation interval → **insufficient evidence**.
- Missing outgoing unit retirement → **insufficient evidence**.

Each mutation ran in a separate in-memory savepoint and rolled back. Shield remained unchanged; both baseline values were checked again after rollback. None of these is a test of a language model.

### Reproduce and inspect

- [Exact SQL](extended/cmdb/03-replacement-control/independent-control.sqlite.sql) · [Original generator and test](extended/cmdb/03-replacement-control/original-run.py) · [Original evidence](extended/cmdb/03-replacement-control/original-evidence.md) · [Original rows](extended/cmdb/03-replacement-control/original-control.csv) · [Reproduced rows](extended/cmdb/03-replacement-control/reproduced-control.csv) · [Negative tests and outcomes](extended/cmdb/03-replacement-control/negative-control-results.csv).
- [CI rows](extended/cmdb/03-replacement-control/configuration-items.csv), [images](extended/cmdb/03-replacement-control/published-images.csv), [raw observations](extended/cmdb/03-replacement-control/source-observations.csv), [reconciliation events](extended/cmdb/03-replacement-control/reconciliation-events.csv), [physical registry rows](extended/cmdb/03-replacement-control/registry-assets.csv), [change evidence](extended/cmdb/03-replacement-control/equipment_changes.csv), [lifecycle events](extended/cmdb/03-replacement-control/asset_lifecycle_events.csv).
- For a fresh control, copy `original-run.py` and `independent-control.sqlite.sql` to a new scratch directory (name the SQL `control.sql` there), then run `python3 original-run.py`. It reads the v5 source in read-only mode, modifies a copy in memory, and writes a cloned fixture and a CSV **only** in that scratch directory. The raw slices here avoid distributing the entire synthetic store in the local dossier.
- [Illustrated sequence](extended/cmdb/visuals/03-replacement.svg) is a diagram. [Mock app source screenshot](extended/cmdb/screenshots/cmdb-source-precedence.png) is a real screenshot, but does **not** show the isolated Forge fixture.


---

## CMDB evidence appendix · Recovery

[Open the local evidence and source files](extended/cmdb/appendix-recovery/README.md).

This is a separate six-table workbench example, not part of the investigation numbering. It is included because original native chat and SQL captures are available. As-of time: 2026-12-02 12:00 UTC.

Apply production/service status scope via the service portfolio links, select enabled backup jobs and policies, independently find the latest successful backup and successful restore at or before cutoff, apply the policy's maximum backup age, then compare recovery evidence with the restore policy. Don't exclude a job just because no passed restore exists unless the question specifically requests a comparison among jobs with one. Prefer a separate “no restore recorded” flag over filling NULL with zero.

| Attempt | Observed output | Important scope difference |
| --- | --- | --- |
| 1 · [Raw](extended/cmdb/appendix-recovery/auto-ontology-attempt-1.json) · [SQL](extended/cmdb/appendix-recovery/auto-ontology-attempt-1.postgresql.sql) | Penny Witness, 92 whole days, overdue | Single result; saved native renderer returned KPI data. |
| 2 · [Raw](extended/cmdb/appendix-recovery/auto-ontology-attempt-2.json) · [SQL](extended/cmdb/appendix-recovery/auto-ontology-attempt-2.postgresql.sql) | Penny Witness, 92 days, 60-day threshold, overdue | Single result again; active-only interpretation did not include degraded services. |
| 3 · [Raw](extended/cmdb/appendix-recovery/auto-ontology-attempt-3.json) · [SQL](extended/cmdb/appendix-recovery/auto-ontology-attempt-3.postgresql.sql) | Penny Witness 92 days, Always Monday Pay 20 days | Explicit active/degraded services and successful restore by cutoff; native bar chart recorded. |

[Penny Witness policy evidence in mock Registry](extended/cmdb/screenshots/cmdb-restore-evidence.png) and [original native chart](extended/cmdb/screenshots/cmdb-restore-age.png). The folder [screenshots](extended/cmdb/screenshots) also has all three native answer/SQL screenshot pairs, cropped to the active conversation, plus the focused third native thread. No chart here is cited as proof of Case 03; those are unrelated analyses.


---

## Technical notes · Runtime and query lifecycle

[Open the local evidence and source files](extended/technical/01-runtime-and-query-lifecycle.md).

**Scope:** NVIDIA Auto Ontology v1.3.0, upstream revision `25318762ed36b717b4d87a6826e09ea42fccef3f`, plus the local labs and custom Codex connector. The upstream source checkout, its docs, the SQL migrations and the captured model/control artifacts are different kinds of evidence. This document describes upstream behavior where indicated; it does not imply that every optional feature was enabled in every run.

### Moving parts

| Component | Owns | Does not own |
|---|---|---|
| Payments Router UI and router PostgreSQL | Orders, receipt and dispatch events, responses, state-at-close snapshots, synthetic return documents | The analyst chat history or model calls |
| CMDB Registry UI and its SQLite v5 snapshot | Machines, deployments, observed and published identity, recovery and governance evidence | The PostgreSQL source connection used by NVIDIA Auto Ontology |
| CMDB synthetic PostgreSQL mirror | A curated export/replica for the analyst workflow | Live SQLite write-back; complete or continuously synchronized production replica |
| Next.js chat and authenticated HTTP gateway | Session identity, public conversation API, UI rendering and persisted conversations | The authoritative payment/CI records |
| NVIDIA Auto Ontology FastAPI backend | Context retrieval, model-driven tool loop, SQL validation/routing and source execution | Granting itself access to objects not allowed by the source account |
| Ingestion / semantic service | Source discovery/metadata, indexing, optional semantic compilation | Replacing job-specific business semantics and validation |
| Separate internal PostgreSQL + pgvector | Application data, catalog metadata, semantic terms/relationships and vector indexes | Either underlying operational dataset |
| Local Codex bridge | Accepted model-call envelope, Codex subprocess, compatibility response | SQL execution, routing changes, CMDB merges or a direct source database connection |
| Analyst validation | Measures, cutoffs, count grain, control SQL, comparison and limitations | Taking displayed prose alone as verification |

### Phase A: register and ingest a source

1. Register the PostgreSQL source with its own login. Use an allowlisted schema and limit its grants independently. A source picker or application setting is not a PostgreSQL grant.
2. Ingest objects and types, keys when available, view/column names and descriptions, with metadata/sample access on eligible objects. The Payments source relies partly on selected views. Views can present stable business grain without exposing raw XML or JSON state transitions as a general interface.
3. The upstream catalog indexes table and column metadata; semantic compilation is separately configured and **off by default upstream**. Where enabled, the per-table pass may derive descriptions and terms, sample the data and suggest links. The cross-table pass may validate candidate references using value overlap and actual source joins. An inferred join is a hypothesis, not a substitute for functional knowledge; overlap may leave several valid matching paths.
4. The internal application database and pgvector store application/semantic metadata, not the operational source of truth. Indexing is not a replicator. CMDB's SQLite-to-PostgreSQL projection is an explicit/independent lab step.
5. What the demonstrations supplied: names and types on allowed tables/views, short notes and operational definitions (e.g. dispatch vs intake, published identity vs hardware), not answer keys, pre-written case controls, or permission to update records. Inspect each case's source for its version and exact data set.

### Phase B: ask, retrieve, run, return

1. The web client sends a request to the authenticated Next.js gateway, `POST /api/chat/completions`. A one-shot call can omit `conversation_id`; a continued conversation uses its own ID and waits for the stream to end. A follow-up can be rewritten into a standalone question with bounded recent context. A rewritten question is not a new source record.
2. The reasoning model chooses the next supported operation. Retrieval can search semantic terms and the catalog, returning names, columns, descriptions and possible join paths. The model does not just get every table's entire contents in the initial prompt.
3. The model proposes SQL. The upstream query tools validate references against the catalog/objects that have been introduced in the run, then execute against the selected source with a time budget. SQL validation and grants reduce risk, but do not tell whether a query chose the correct grain, selected the valid observation, or counted an ACK as settlement.
4. Tool output feeds the next model step. On success the final SQL and result rows are returned; on SQL failure or missing evidence the run can revise, stop or report a failure. Preserve the actual SQL and rows separately from the explanation.
5. For a chart-capable native chat turn, result formatting/visualization happens after the SQL result; upstream controls chart generation through an instance setting. The lab workbench's separate on-demand visualization path should not be presented as a default capability of the core SQL agent. Never treat a chart or table screenshot as stronger evidence than the returned rows and scope.

#### Practical SSE contract

| Event | What to log locally (sanitized) | What to avoid |
|---|---|---|
| `step` | Timestamp, public stage label, start/end | Confidential text, raw session payloads or private reasoning traces |
| `sql` | Emitted, validated SQL, source scope, normalized date window | Claiming it has finished at this stage |
| `result` | SQL, returned rows, row count, user-visible answer | Assuming every source row was returned; inspect limits |
| `charts` | Chart spec/visual and associated result key, when emitted | Treating chart aggregation as a second data-validation path |
| `error` | Functional failure, sanitized diagnostic, result status | Labeling timeouts or partial data as no anomalies |
| `[DONE]` | Run termination status | Sending the next turn early to the same conversation |

Do not pass credentials in example URLs or copy raw authentication files. The Next.js gateway identifies users before talking to the backend; the internal service relies on that trust boundary and is not the endpoint to expose on the LAN. For the precise spec see [official conversation API at v1.3.0](https://github.com/NVIDIA/auto-ontology/blob/v1.3.0/docs/conversation-api.md) and [official architecture at v1.3.0](https://github.com/NVIDIA/auto-ontology/blob/v1.3.0/docs/architecture.md).

### What was substituted in the lab

The custom bridge accepts a compatible chat-completions request, feeds its envelope into an ephemeral Codex invocation with the configured `gpt-6-luna` reasoning model, and converts the response to the shape expected by NVIDIA Auto Ontology. It limits request size, parallelism and runtime, accepts only expected tool names and JSON arguments, and rejects evidence of Codex invoking unrelated native tools. A model can *propose* a declared function call; the framework owns executing that tool. The compatible model-side call is non-streaming; the user-facing chat gateway can still emit SSE. This repository documents the integration. It does not include the connector implementation, authentication material, session files or live addresses.

Installing the query stack locally does not make **Luna inference** local. Upstream v1.3.0 names NVIDIA Nemotron 3.5 Lightning 30B-A3B in its reference configuration: roughly 30B stored parameters and ~3B active in the mixture-of-experts model per token. No Nemotron-versus-Luna benchmark was run and there is no equivalence claim. See [upstream configuration](https://github.com/NVIDIA/auto-ontology/blob/v1.3.0/.env.example) and [NVIDIA's model card](https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Lightning-30B-A3B-NVFP4).

### Strong and weak evidence in these trials

- Strong: original native/chat or API capture, full query, typed rows, stable replay/snapshot ID, independently explained and executed SQL, row-level comparisons.
- Useful but weaker: existing screenshots of a mock UI unrelated to the exact run, reconstructed diagrams/charts, README tables without raw records.
- Not established: production throughput, payment-network certification, ability to run without a suitable model, guaranteed semantic correctness, or safety of making inventory changes from an answer.
- When values disagree, preserve the first prompt and result, the correction and the rerun as separate artifacts; record if only the control ran. A polished chart must never be substituted for a missing Auto Ontology run.


---

## Technical notes · Database layout and reproduction

[Open the local evidence and source files](extended/technical/02-database-layout-and-reproduction.md).

### Database inventory

| Layer | Engine | Important boundary |
|---|---|---|
| Router's physical replay store | PostgreSQL | Original router objects, state and versions in `router`; isolated extended replay DB `payments_lab_replay_20261202_extended`. Separate short QA replay used by some investigations. Never silently substitute one. |
| Router's query interface | PostgreSQL views | `ontology_payments_month` selected projections; populated via query over the router store, not a model-authored table. The QA replay has its own approved views and must use its own controls. |
| Registry's app store | SQLite | `CMDB-Lab/data/cmdb-v5.sqlite3` is the operational mock snapshot read by the app. Extracted DDL, column metadata, constraints and counts here reflect the active local file. |
| Registry's query interface | PostgreSQL | Curated mirror of the SQLite data; physical asset registry, discovery observations, published images and reconciliation events remain disjoint. Instance-specific permissions and source scope in the CMDB evidence. |
| NVIDIA Auto Ontology catalog | PostgreSQL + pgvector | Application settings/chat and semantic metadata. This is not the Payments or CMDB source database. |

#### Payment join keys and time semantics

- `router.orders.id` is the business-order grain; message IDs, versions and transport references are different things. Canonical reporting can group complete types such as `pacs.008.001.08` under `pacs.008` without turning wrapper/status/return messages into original orders.
- Incoming first receipt follows `receive_messages → messages → message_versions` for the original receipt. Outgoing actual dispatch follows `dispatch_attempts → message_versions → messages`: looking up an outgoing order in the inbound-original view silently drops outgoing records.
- The chart/report grain may be family × direction, or month × rail. Use half-open date boundaries in Eastern Time on the correct event, not the router's ingestion day for both directions. A first dispatch being outside the window is not fixed by a retry inside it.
- Responses join to the actual original dispatch with `(order_id, dispatch_key)`, not just any response for the order. `ACK` is transport, not settlement. `SETTLEMENT_REPORTED` is stated external business evidence in the fixture, not proof of customer posting. A partial return is its own dated document. Count or sum it at return grain before joining.
- `payment_orders.current_router_state` is current state. A historical close uses the appropriate `daily_closings.report_at` and `order_closing_snapshots`. For early/late observations, use the timestamp at which evidence was available, not just its effective date.
- The extended inbound and outbound source views explicitly allow `pacs.008` and `pacs.009` original value orders. Finding only two families in that view is not proof that real SWIFT/Fedwire support only two message families; likewise it is not proof of exhaustive coverage of a differently configured dataset.
- Balances and totals are in minor units in the control extracts where possible. Never add USD principal to EUR principal; format units only at the presentation boundary.

#### CMDB join keys and evidence rules

- `business_applications.id` is a logical product; `services.id` is a deployment/service instance linked via `service_portfolio_links`. Service names alone do not identify deployments; environment is a dimension.
- `cis.id` identifies a configuration item. `published_ci_images` supplies the published view. The most relevant `ci_reconciliation_events` row ties an observed input to a published identity; `source_asset_observations` keeps raw scanner fields and event times.
- Check `physical_asset_registry` before recommending a merge. Compare manufacturer, authoritative serial, lifecycle, the physical record and expected date, not merely hostname/NE. An absent serial is not equality or permission to merge.
- A completed physical replacement and a firmware-induced identity split can create near-identical pairs. Check both hardware identities, approved change and operational evidence as of a fixed timestamp. A model cannot infer evidence the reader cannot access.
- For the recovery anomaly, a passing backup is not a recent restore proof. Join the appropriate service and policy to the dated successful restore evidence. Audit stale data and effective/observed times separately.

### Reproduction ladder

1. Start with each case's original prompt, captured SQL and returned rows. Record what was actually shown: a result file, screenshots, an original model run, or control-only.
2. Establish source variant and clock first, using the case workbook and the read-only permission check. For PostgreSQL use the correct lab database and schema. A source account with `CONNECT`, schema `USAGE` and selected `SELECT` need not have underlying raw permissions. Never give the chat a privileged owner just to make a demonstration pass.
3. Run the **independent** control on the same case variant and scope, using a read-only transaction. Preserve the CSV, row count, relevant units, order/receipt/dispatch grain and any timestamp normalization. Use parameterization for intentional reruns.
4. Compare typed keys and values as sets after a documented normalization. Sorting, case, version suffixes and pretty-number formatting are presentation, not extra rows. If a count is wrong, compare row IDs, first-event timestamps and duplicate handling before changing the prompt.
5. Save a new run separately. Use no tester writes, no replays over existing evidence, no production database credentials and no bulk sensitive payloads. The control should remain outside the prompt and model-accessible schema.

`../schema/` contains exact SQLite DDL/metadata and read-only Payments view definitions extracted from the source migrations. It is documentation, not a deployment bundle to apply to another database. The SQL inventory from migrations records declared names, not the complete live catalog. Neither input contains the secrets needed to connect.
