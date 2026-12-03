# Payment Lab · local working dossier

This is a raw, reproducible evidence pack, separate from the public-facing case-study documentation. The datasets are synthetic. Do not conflate a payment order with a protocol message or make a production performance claim from these experiments.

| Case | Briefing | Original captured result | Fresh independent source evidence |
|---|---|---|---|
| 01 · Weekly SWIFT by ISO family | [Case 01](01-weekly-swift/README.md) | Native chat screenshots and the question, generated SQL, result rows and chart metadata | 1,059 eligible orders, four versioned result groups |
| 02 · Monthly SWIFT and Fedwire audit | [Case 02](02-monthly-audit/README.md) | Original Workbench model response, SQL, result rows, event summary and measured end-to-end duration | 17,740 eligible orders; 11,026 in full November; 91 outbound intake-vs-dispatch month shifts |
| 03 · Partial returns after reported settlement | [Case 03](03-partial-returns/README.md) | Original QA SSE result, question and generated SQL, plus archived raw/view SQL | Four documents over two orders; 14/14 model output fields matched |

## Evidence classes

- **Actual screen capture:** preserved PNG pixels from a real lab UI. The native weekly answer and SQL captures are direct evidence. The three [router UI captures](app-captures/) are context only (queue board, replay and historical close); the replay views include other periods/cohorts and are not screenshots of any of the three query results.
- **Original execution artifact:** archived answer, generated SQL, result rows, event summary or SQL control from the original runs. These do not contain private model reasoning. A step label such as “Preparing query” is a UI status, not an explanation of the query.
- **Fresh deterministic check:** re-execution of the original generated SQL under scoped roles and a separate reconstruction over source records. No new model request, configuration change, mutation, capture of a signed-in personal browser, or new claims of original execution.
- **Reconstructed figure:** a new local SVG/HTML visual derived from verified rows; not a screenshot of Auto Ontology. Do not present it as an interface capture. No original case-specific model UI screenshot was available for cases 02 and 03.

## Database boundaries and grains

| Concept | Extended monthly replay / cases 01–02 | Older QA replay / case 03 |
|---|---|---|
| Database | `payments_lab_replay_20261202_extended` | `payments_lab_replay_20261128` |
| Ontology schema | `ontology_payments_month` | `ontology_payments_qa` |
| Application source tables | `router` schema | `router` schema |
| Counting unit | One eligible original order | A return document, aggregated to one row per order/currency |
| Reader | `ontology_payments_month_reader` | `ontology_payments_qa_reader` |
| Clock | ET reporting date, UTC event instants | Original generated SQL uses November UTC; strict comparator uses November ET |

A business payment enters routing as an order with an internal ID and a display control number. Raw data in `router.orders` stores routing attributes in a JSON document, e.g. direction and rail; the projected `payment_orders` shows these as named columns. Join lifecycle objects by `order_id` and scoped links, never by an amount, bank label or string prefix. The user-facing control number may appear as **CIN** in the interface, **ICN** (`icn`) in older QA output and `irn` in historical storage; that does not change the business payment grain.

- Inbound evidence: `receive_messages` → `messages` by message sequence → `message_versions` where version is 1, referenced by the original receipt, versus the order intake clock.
- Outbound evidence: `dispatch_attempts.message_version_id` → exact `message_versions.id` → `messages.sequence` → original family. Preserve actual dispatch and don't count retries as new orders.
- Network replies: `network_responses.dispatch_key` belongs to the exact dispatch; independent transport ACK and business status. Neither is automatically credit in the core. The first business response uses timestamp and response ID as tie-break.
- As-of closes: `replay_day_orders` has an order/date grain and a closing classification; `replay_day.report_at` gives the cutoff instant. Its value is not the same as the current order status or a calendar date.
- Returns: `payment_returns` references order, exact dispatch and validated message version; a payment can have more than one return. Never sum USD and EUR. Amounts in this specific pack use USD/EUR, both with two decimal places; do not hardcode two for unrelated currencies.

[Source schema snapshots](schema/) contain the synthetic lab SQL definitions as inspectable material, not a fresh migration to apply indiscriminately. Access proof [monthly result](02-monthly-audit/raw/permissions-summary.csv): relevant SELECT + namespace USAGE granted, raw order/message reads and mutations not authorized through that credential. Two controls serve different roles: an independent reader of synthetic source records checks business truth, while an Ontology reader proves the generated query can run without extra privileges.

## Repeat the checks

1. Use the same Mac mini containers, databases and current synthetic snapshots. Review the SQL and any DB/version differences before reuse.
2. Run `bash tools/export-read-only.sh` to re-export the fresh result evidence. It opens short `BEGIN READ ONLY` transactions, exits with `ROLLBACK`, sets a query timeout and never makes a model call.
3. Run `python3 tools/validate-and-render.py`. It compares archived model rows, verbatim generated SQL re-execution, and independently computed raw sums; it regenerates figures, row aggregations and SHA-256 manifest.
4. Run `python3 tools/evidence-pages.py` to rebuild the optional local evidence sheets, then refresh checksums with step 3 if you change them.
5. Check the field counts and inspect exceptions instead of assuming a matching aggregate proves sound semantics. [Machine-readable summary](validation-summary.json).

All comparisons are scoped to the data available in these labs; endpoint credentials, database passwords, personal messages, database dumps and unrelated records are excluded. `SHA256SUMS.txt` records integrity of this working pack.
