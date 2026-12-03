# 01 · Weekly SWIFT payments by original message family

**Use case.** Operations wants an executive volume chart for the most recent complete requested week: the number of business payments actually received/sent over SWIFT, separated by family. Not a monetary total, payment status chart, or all message traffic.

## Origin of the result

Exact original question in [payments-9.json](raw/payments-9.json):

> How many SWIFT payments did we receive and send by type, Nov 23–29, 2026? Count each payment once. Give me one row per type and direction with a single count, then chart received vs. sent.

The Native NVIDIA Auto Ontology thread's artifact reports **80.394 s** end-to-end and stages `react_sql_agent` and `format_and_respond`. The event labels include step / SQL / result / chart. These are run observations rather than a general performance claim. The saved conversation JSON has the generated query and chart payload. [payments-8.json](raw/payments-8.json) is a separate same-prompt run kept as alternative evidence, not averaged or merged.

| Base family | Original version observed | Received | Sent | Total |
|---|---|---:|---:|---:|
| pacs.008 | pacs.008.001.08 | 292 | 517 | 809 |
| pacs.009 | pacs.009.001.08 | 53 | 197 | 250 |
| Total | | 345 | 714 | 1,059 |

Only those original family/version pairs exist in the scoped rows; the result is not a list of all real network capabilities. Grouping by family is a deterministic editorial transform on four versioned rows, not what the generated query itself returned.

## What to join, and why

1. Define eligibility: verified original value message in the replay, SWIFT only. No status messages, ACKs, returns or unreleased submission offers. The curated views limit original messages to the selected pacs.008 and pacs.009 profiles in this lab. That explicit allowlist must be reviewed if onboarding new original payment types.
2. Inbound: match `router.orders.id` to `router.receive_messages.order_id`. Match the receipt's `message_sequence` to the envelope row and require initial version 1. Sort per order/rail by captured timestamp, sequence and version, and keep the earliest eligible receipt. Assign reporting date from `captured_at AT TIME ZONE 'America/New_York'`.
3. Outbound: match an actual `dispatch_attempts` row on the appropriate rail; follow `message_version_id` back to the dispatched message; the initial instruction or received-message view cannot tell you which outgoing message was actually sent. Keep first dispatch by timestamp and attempt ID.
4. Deduplicate before grouping, split directions, then group by versioned type. For presentation regex/field-split maps the version to `pacs.NNN`; this pack uses the first two dot-delimited components, not a string prefix truncation that might misclassify new types. Week bounds are half-open `[2026-11-23,2026-11-30)`, in ET.
5. Validate direction/family separately. An incorrectly joined inbound-only model can still return plausible inbound totals but miss all outbound. The independent controls preserve the whole set of order IDs.

## Audit of the model query, not just its numbers

The [generated SQL](raw/generated-as-observed.sql) keys inbound to `payment_orders.received_date_et`, not the more exact `received_original_payment_messages.captured_at`. Both clocks happened to fall on the same day for every inbound order in the tested slice, with **zero membership differences**. The raw SQL's broader guard retains an order if it belongs to the week under either clock, so excluded edge cases cannot disappear before the comparison. The apparent correctness is sample-specific; production code should use the receipt clock expressly. Outbound uses the view's first dispatch day. The generated query uses `UNION` and then `COUNT(DISTINCT order_id)`; a disjoint, unique per-direction source makes `UNION ALL` more direct in a fixed control. Neither approach must deduplicate on amount or message text.

**Verification:** four rows matched across the archived capture, re-executed model SQL under the scoped role, and an independent raw event-to-order reconstruction. The 1,059 lineage rows include timestamps, original types, internal IDs, message version IDs and dispatch keys; there is no payload XML or private data.

## Original screen captures and plot

- [Final answer, table and chart](visuals/swift-weekly-results.png) · [SQL opened during the run](visuals/swift-weekly-sql.png). These are preserved native UI captures.
- [Original thread capture](visuals/payments-9-native-thread.png) · [Original live capture](visuals/payments-9-native-live.png). Same run evidence, additional framing, not distinct experiments.
- [New chart, reproduced from the verified rows](visuals/verified-family-chart.svg), not a UI capture.
- [Versioned observed rows](raw/versioned-result-rows.csv) · [family pivot](raw/family-pivot.csv) · [day/family detail](raw/daily-family-control.csv) · [1,059 source-lineage rows](raw/order-level-control.csv) · [independent SQL](raw/order-level-control.sql) · [same generated SQL re-executed](raw/generated-sql-reexecution.csv).

[One-page evidence sheet](visuals/evidence-sheet.html) · [Rendered evidence sheet PNG](visuals/evidence-sheet-reconstructed.png). This is a reconstruction, not a native chat capture.
