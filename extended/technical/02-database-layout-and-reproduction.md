# Physical DBs, queryable projections and reproduction

## Database inventory

| Layer | Engine | Important boundary |
|---|---|---|
| Router's physical replay store | PostgreSQL | Original router objects, state and versions in `router`; isolated extended replay DB `payments_lab_replay_20261202_extended`. Separate short QA replay used by some investigations. Never silently substitute one. |
| Router's query interface | PostgreSQL views | `ontology_payments_month` selected projections; populated via query over the router store, not a model-authored table. The QA replay has its own approved views and must use its own controls. |
| Registry's app store | SQLite | `CMDB-Lab/data/cmdb-v5.sqlite3` is the operational mock snapshot read by the app. Extracted DDL, column metadata, constraints and counts here reflect the active local file. |
| Registry's query interface | PostgreSQL | Curated mirror of the SQLite data; physical asset registry, discovery observations, published images and reconciliation events remain disjoint. Instance-specific permissions and source scope in the CMDB evidence. |
| NVIDIA Auto Ontology catalog | PostgreSQL + pgvector | Application settings/chat and semantic metadata. This is not the Payments or CMDB source database. |

### Payment join keys and time semantics

- `router.orders.id` is the business-order grain; message IDs, versions and transport references are different things. Canonical reporting can group complete types such as `pacs.008.001.08` under `pacs.008` without turning wrapper/status/return messages into original orders.
- Incoming first receipt follows `receive_messages → messages → message_versions` for the original receipt. Outgoing actual dispatch follows `dispatch_attempts → message_versions → messages`: looking up an outgoing order in the inbound-original view silently drops outgoing records.
- The chart/report grain may be family × direction, or month × rail. Use half-open date boundaries in Eastern Time on the correct event, not the router's ingestion day for both directions. A first dispatch being outside the window is not fixed by a retry inside it.
- Responses join to the actual original dispatch with `(order_id, dispatch_key)`, not just any response for the order. `ACK` is transport, not settlement. `SETTLEMENT_REPORTED` is stated external business evidence in the fixture, not proof of customer posting. A partial return is its own dated document. Count or sum it at return grain before joining.
- `payment_orders.current_router_state` is current state. A historical close uses the appropriate `daily_closings.report_at` and `order_closing_snapshots`. For early/late observations, use the timestamp at which evidence was available, not just its effective date.
- The extended inbound and outbound source views explicitly allow `pacs.008` and `pacs.009` original value orders. Finding only two families in that view is not proof that real SWIFT/Fedwire support only two message families; likewise it is not proof of exhaustive coverage of a differently configured dataset.
- Balances and totals are in minor units in the control extracts where possible. Never add USD principal to EUR principal; format units only at the presentation boundary.

### CMDB join keys and evidence rules

- `business_applications.id` is a logical product; `services.id` is a deployment/service instance linked via `service_portfolio_links`. Service names alone do not identify deployments; environment is a dimension.
- `cis.id` identifies a configuration item. `published_ci_images` supplies the published view. The most relevant `ci_reconciliation_events` row ties an observed input to a published identity; `source_asset_observations` keeps raw scanner fields and event times.
- Check `physical_asset_registry` before recommending a merge. Compare manufacturer, authoritative serial, lifecycle, the physical record and expected date, not merely hostname/NE. An absent serial is not equality or permission to merge.
- A completed physical replacement and a firmware-induced identity split can create near-identical pairs. Check both hardware identities, approved change and operational evidence as of a fixed timestamp. A model cannot infer evidence the reader cannot access.
- For the recovery anomaly, a passing backup is not a recent restore proof. Join the appropriate service and policy to the dated successful restore evidence. Audit stale data and effective/observed times separately.

## Reproduction ladder

1. Start with each case's original prompt, captured SQL and returned rows. Record what was actually shown: a result file, screenshots, an original model run, or control-only.
2. Establish source variant and clock first, using the case workbook and the read-only permission check. For PostgreSQL use the correct lab database and schema. A source account with `CONNECT`, schema `USAGE` and selected `SELECT` need not have underlying raw permissions. Never give the chat a privileged owner just to make a demonstration pass.
3. Run the **independent** control on the same case variant and scope, using a read-only transaction. Preserve the CSV, row count, relevant units, order/receipt/dispatch grain and any timestamp normalization. Use parameterization for intentional reruns.
4. Compare typed keys and values as sets after a documented normalization. Sorting, case, version suffixes and pretty-number formatting are presentation, not extra rows. If a count is wrong, compare row IDs, first-event timestamps and duplicate handling before changing the prompt.
5. Save a new run separately. Use no tester writes, no replays over existing evidence, no production database credentials and no bulk sensitive payloads. The control should remain outside the prompt and model-accessible schema.

`../schema/` contains exact SQLite DDL/metadata and read-only Payments view definitions extracted from the source migrations. It is documentation, not a deployment bundle to apply to another database. The SQL inventory from migrations records declared names, not the complete live catalog. Neither input contains the secrets needed to connect.
