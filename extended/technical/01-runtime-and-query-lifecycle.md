# Runtime anatomy: from a question to rows the analyst can check

**Scope:** NVIDIA Auto Ontology v1.3.0, upstream revision `25318762ed36b717b4d87a6826e09ea42fccef3f`, plus the local labs and custom Codex connector. The upstream source checkout, its docs, the SQL migrations and the captured model/control artifacts are different kinds of evidence. This document describes upstream behavior where indicated; it does not imply that every optional feature was enabled in every run.

## Moving parts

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

## Phase A: register and ingest a source

1. Register the PostgreSQL source with its own login. Use an allowlisted schema and limit its grants independently. A source picker or application setting is not a PostgreSQL grant.
2. Ingest objects and types, keys when available, view/column names and descriptions, with metadata/sample access on eligible objects. The Payments source relies partly on selected views. Views can present stable business grain without exposing raw XML or JSON state transitions as a general interface.
3. The upstream catalog indexes table and column metadata; semantic compilation is separately configured and **off by default upstream**. Where enabled, the per-table pass may derive descriptions and terms, sample the data and suggest links. The cross-table pass may validate candidate references using value overlap and actual source joins. An inferred join is a hypothesis, not a substitute for functional knowledge; overlap may leave several valid matching paths.
4. The internal application database and pgvector store application/semantic metadata, not the operational source of truth. Indexing is not a replicator. CMDB's SQLite-to-PostgreSQL projection is an explicit/independent lab step.
5. What the demonstrations supplied: names and types on allowed tables/views, short notes and operational definitions (e.g. dispatch vs intake, published identity vs hardware), not answer keys, pre-written case controls, or permission to update records. Inspect each case's source for its version and exact data set.

## Phase B: ask, retrieve, run, return

1. The web client sends a request to the authenticated Next.js gateway, `POST /api/chat/completions`. A one-shot call can omit `conversation_id`; a continued conversation uses its own ID and waits for the stream to end. A follow-up can be rewritten into a standalone question with bounded recent context. A rewritten question is not a new source record.
2. The reasoning model chooses the next supported operation. Retrieval can search semantic terms and the catalog, returning names, columns, descriptions and possible join paths. The model does not just get every table's entire contents in the initial prompt.
3. The model proposes SQL. The upstream query tools validate references against the catalog/objects that have been introduced in the run, then execute against the selected source with a time budget. SQL validation and grants reduce risk, but do not tell whether a query chose the correct grain, selected the valid observation, or counted an ACK as settlement.
4. Tool output feeds the next model step. On success the final SQL and result rows are returned; on SQL failure or missing evidence the run can revise, stop or report a failure. Preserve the actual SQL and rows separately from the explanation.
5. For a chart-capable native chat turn, result formatting/visualization happens after the SQL result; upstream controls chart generation through an instance setting. The lab workbench's separate on-demand visualization path should not be presented as a default capability of the core SQL agent. Never treat a chart or table screenshot as stronger evidence than the returned rows and scope.

### Practical SSE contract

| Event | What to log locally (sanitized) | What to avoid |
|---|---|---|
| `step` | Timestamp, public stage label, start/end | Confidential text, raw session payloads or private reasoning traces |
| `sql` | Emitted, validated SQL, source scope, normalized date window | Claiming it has finished at this stage |
| `result` | SQL, returned rows, row count, user-visible answer | Assuming every source row was returned; inspect limits |
| `charts` | Chart spec/visual and associated result key, when emitted | Treating chart aggregation as a second data-validation path |
| `error` | Functional failure, sanitized diagnostic, result status | Labeling timeouts or partial data as no anomalies |
| `[DONE]` | Run termination status | Sending the next turn early to the same conversation |

Do not pass credentials in example URLs or copy raw authentication files. The Next.js gateway identifies users before talking to the backend; the internal service relies on that trust boundary and is not the endpoint to expose on the LAN. For the precise spec see [official conversation API at v1.3.0](https://github.com/NVIDIA/auto-ontology/blob/v1.3.0/docs/conversation-api.md) and [official architecture at v1.3.0](https://github.com/NVIDIA/auto-ontology/blob/v1.3.0/docs/architecture.md).

## What was substituted in the lab

The custom bridge accepts a compatible chat-completions request, feeds its envelope into an ephemeral Codex invocation with the configured `gpt-6-luna` reasoning model, and converts the response to the shape expected by NVIDIA Auto Ontology. It limits request size, parallelism and runtime, accepts only expected tool names and JSON arguments, and rejects evidence of Codex invoking unrelated native tools. A model can *propose* a declared function call; the framework owns executing that tool. The compatible model-side call is non-streaming; the user-facing chat gateway can still emit SSE. This repository documents the integration. It does not include the connector implementation, authentication material, session files or live addresses.

Installing the query stack locally does not make **Luna inference** local. Upstream v1.3.0 names NVIDIA Nemotron 3.5 Lightning 30B-A3B in its reference configuration: roughly 30B stored parameters and ~3B active in the mixture-of-experts model per token. No Nemotron-versus-Luna benchmark was run and there is no equivalence claim. See [upstream configuration](https://github.com/NVIDIA/auto-ontology/blob/v1.3.0/.env.example) and [NVIDIA's model card](https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Lightning-30B-A3B-NVFP4).

## Strong and weak evidence in these trials

- Strong: original native/chat or API capture, full query, typed rows, stable replay/snapshot ID, independently explained and executed SQL, row-level comparisons.
- Useful but weaker: existing screenshots of a mock UI unrelated to the exact run, reconstructed diagrams/charts, README tables without raw records.
- Not established: production throughput, payment-network certification, ability to run without a suitable model, guaranteed semantic correctness, or safety of making inventory changes from an answer.
- When values disagree, preserve the first prompt and result, the correction and the rerun as separate artifacts; record if only the control ran. A polished chart must never be substituted for a missing Auto Ontology run.
