# 03 · Partial returns after reported settlement

## Operations question

An analyst reviewing past open queues notices that orders eventually dispatched and then had some principal returned. Identify orders for which all three statements can be proven on historical evidence: the order was open on at least one prior close, its qualifying dispatch had a first business response of `SETTLEMENT_REPORTED`, and return documents arrived after that exact response. This is not a generic RETURNED current state lookup and not a settlement ledger investigation.

This run used the older, isolated synthetic QA replay, not the expanded monthly data from cases 01–02. Its schema could safely expose the exact dispatch response attributes without exposing raw tables. [Original exact question, response, SQL and SSE summary](raw/02-returns-sse.json), retained in original language and field order.

| Currency | Earlier open closes | Return docs | Principal | Returned | Not returned |
|---|---:|---:|---:|---:|---:|
| USD | 2 | 2 | 1,470.31 | 980.20 | 490.11 |
| EUR | 1 | 2 | 1,280.00 | 853.32 | 426.68 |

The difference is **principal not covered by the qualifying documents**, not independently verified funds still outstanding or customer balance. Both payments were about two thirds returned. Never combine currencies or sum amounts after attaching repeating close snapshots.

## The five logical relations

1. **`payment_returns`/raw `router.payment_returns`:** grain return document. Keep exact return ID, order, currency, dispatch key, receipt instant, amount and reason code. Validate raw return ID uniqueness before summing.
2. **`network_dispatches` / raw `dispatch_attempts`:** network attempt. Join by *both* order and dispatch identity in the model and control, not just order. Two different network attempts may have different replies. No future or unmatched dispatch qualifies.
3. **First business response / raw `network_responses`:** for the exact dispatch order by recorded timestamp then response ID and select the earliest **business** response (not transport ACK). Require status `SETTLEMENT_REPORTED`; require strict time order. A later settlement response following an initial `ACCEPTED` is a different population under this question as written, even if finance might want that population too.
4. **`order_closing_snapshots` linked to `daily_closings`:** use `report_at` as an instant and `close_state='OPEN'`, counting distinct business days strictly before the earliest qualifying dispatch. Counting a current order state or comparing string dates is not equivalent. Keep one per-order count after grouping.
5. **`payment_orders` / raw `orders`:** retrieve order control number, currency, rail, and original principal. Enforce currency match and separate grouping. A full return is not partial: the stricter report additionally requires (0 < total qualifying return < principal).

## Example timeline · source instants in UTC

- **USD** `P20261126031737-002811`: OPEN on business dates Nov 25 and 26; dispatched Nov 27 14:00:04.473Z; first business settlement reported 14:00:08.456Z; two AC04 documents arrived 14:04:34.354Z and 14:22:51.233Z. Each returned 49,010 minor units. Total `98,020 < 147,031`; difference 49,011.
- **EUR** `P20261126170636-003135`: OPEN on business date Nov 26; dispatched Nov 27 14:00:05.685Z; first business settlement reported 14:00:07.350Z; two AC04 documents arrived 14:17:57.657Z and 14:22:33.115Z. Each returned 42,666 minor units. Total `85,332 < 128,000`; difference 42,668.
- **Read the close clock carefully.** Business date Nov 26 used a 2026-11-27 04:59:59.999Z report cutoff: it is a Nov 26 ET close, not a Nov 27 ET report day.

## The hard part: two independent one-to-many grains

Joining return documents to prior close rows directly creates a Cartesian multiplicity per order. The USD payment has 2 returns × 2 prior closes = 4 joined edges; naïvely summing would yield `196,040` minor units, above its principal. `COUNT(DISTINCT return_id)` alone does not repair that incorrect sum. First aggregate the qualifying returns to one row per order/currency (while retaining earliest qualifying dispatch), independently count prior closes, then join the one-row-per-order/currency results. The strict row-level evidence is kept at return-document grain and carries open dates as traceability arrays; do not sum its repeated `total_returned_minor_units` across rows.

## What actually passed and residual weaknesses

- Original model run: **163.63 s**, two rows, **14/14 values** matched the source-table reference. The archives include SQL, question and status events; those do not expose private model reasoning.
- Verbatim model SQL was executed again as the QA reader and still matched. The **new independent check** also uses America/New_York November bounds and enforces partial-only amounts; the four documents/two orders are unchanged.
- Original model SQL uses UTC November limits, not the wider solution's ET reporting calendar; those particular four Nov 27 receipts were not near a boundary. The model query also doesn't have an explicit predicate rejecting full returns after aggregation. It returned two partials on this QA replay, but the original query is not a general-purpose “partial returns only” standard. Use the strict predicate for real reporting.
- The source-row validation checks instants and document uniqueness, not production settlement, P&L, customer credits, or whether the rail accepted a final external reversal.
- The [completed native chat and expanded SQL were recovered](../../native-captures/payments/CAPTURES.md), but no authentic in-progress frame remains. Follow the archived SSE and controls; do not present reconstructed figures as original chat.
- The [isolated SQL stress tests](../../checks/README.md#payments-03--utc-boundary-and-full-returns) reproduced the UTC/month-boundary and full-return failure modes on made-for-test inputs, without changing the original results.

## Resources

- [Source return documents with dispatch, response, and prior closing instants](raw/qualified-documents-control.csv) · [strict independent raw SQL](raw/qualified-documents-control.sql) · [one-row-per-order verification](raw/independent-order-aggregate.csv) · [amount bridge and ratios](raw/amount-bridge.csv).
- [Exact generated SQL](raw/generated-as-observed.sql) · [fresh scoped re-execution](raw/generated-sql-reexecution.csv) · [archived scoped SQL](raw/02-returns-view-control.sql) · [archived raw source controls](raw/raw-controls.sql). The latter has two case exports (prior carryover followed by returns), so the bundled output is not a single regular CSV table.
- [Schematic chronology](visuals/qualified-return-event-order.svg) · [returned vs. not-returned principal](visuals/payment-return-amount-bridge.svg). Both intentionally labelled as reconstructed; do not combine currency amounts. Chronology spacing shows sequence, not elapsed time.

[One-page evidence sheet](visuals/evidence-sheet.html) · [Rendered evidence sheet PNG](visuals/evidence-sheet-reconstructed.png). This is a reconstruction, not a native chat capture.
