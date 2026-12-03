# Implementation and evaluation setup

[Case study overview](README.md) · [Payments](payments/) · [CMDB](cmdb/) · [Validation](validation.md)

## Two mock applications, two scoped data sources

The Payments Router replays an order lifecycle, including receipts, dispatch attempts, network responses, closing snapshots and returns. The CMDB Registry keeps physical assets, scanner observations and published configuration records separate. Both are synthetic. NVIDIA Auto Ontology sees only the registered PostgreSQL sources and the objects granted to its source roles.

```mermaid
flowchart TB
  subgraph LOCAL["Local lab stack"]
    direction TB
    PR["Payments Router · mock app"] --- PD[("Payments · synthetic PostgreSQL")]
    CR["CMDB Registry · mock app"] --- CD[("CMDB · synthetic PostgreSQL")]
    PD <-->|"Read-only: approved tables and views"| AO["NVIDIA Auto Ontology<br/>Catalog → draft SQL → execute"]
    CD <-->|"Read-only: approved tables and views"| AO
    AO <-->|"Model request / response"| X["Custom Codex connector"]
  end
  UI["Analyst chat"] <-->|"Question / SQL and rows"| AO
  X <-->|"Codex requests"| L["GPT-6 Luna<br/>Non-local inference"]
  classDef pay fill:#f3f7fe,stroke:#97b5de,color:#15263a;
  classDef cmdb fill:#f1f9f6,stroke:#8cbcaf,color:#15263a;
  classDef query fill:#f5f9ee,stroke:#a7bd8a,color:#15263a;
  classDef model fill:#f8f4fc,stroke:#b8a3d2,color:#15263a;
  class PR,PD pay;
  class CR,CD cmdb;
  class AO,UI query;
  class X,L model;
```

[Static architecture diagram](assets/lab-architecture.svg)

## What context the system got

I did not give the agent a polished data dictionary or a query written for each question. It could discover the schema of the selected objects, inspect sample values and use short descriptions and a few definitions. The permissions determined **what it could read**; the documentation determined **how much meaning it was given up front**. Those are different limits.

For example, the payment catalog distinguished an inbound receipt from an outbound dispatch. It did not get the expected count or the reference SQL. The CMDB reconciliation run had access to source observations and published images, but there was no column with the correct recommendation. Some prompts were refined after a bad result; those attempts are reported separately.

## Who needs access?

| Role | Minimum access for the lab workflow |
| --- | --- |
| **Analyst** | Access to the NVIDIA Auto Ontology workspace or chat and the approved lab source. No direct PostgreSQL credentials are needed to ask questions through the chat. |
| **Integration administrator** | Permission to register the PostgreSQL sources, ingest metadata and configure the model endpoint. This is separate from the analyst's everyday access. |
| **Database source account** | PostgreSQL `CONNECT`, namespace `USAGE` and `SELECT` on the approved tables and views. No need for table writes, schema changes, superuser privileges or unfettered access to the database. |

The [Payments source permission check](payments/source-permission-check.csv) confirmed that the account could read the selected views but could not query the raw orders or raw message versions, update orders, or create schema objects.

This is a description of the lab's access model, not an assertion that the local setup implements every production governance control. The case study does not publish live endpoints, credentials, dumps or model session data.

## Default model and what ran here

The [upstream default reasoning configuration](https://github.com/NVIDIA/auto-ontology/blob/main/.env.example) specifies **NVIDIA Nemotron 3.5 Lightning 30B-A3B**. The name refers to about **30 billion total parameters**, with about **3 billion active per token** in its mixture-of-experts architecture. Fewer active parameters reduce computation per token, but the other weights still have to be stored. NVIDIA documents [local serving options](https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Lightning-30B-A3B-NVFP4#local-ai-rtx-5090-dgx-spark-and-rtx-6000-pro) for suitable hardware; the available memory, quantization, serving runtime and context length still matter. The upstream defaults can use NVIDIA-hosted endpoints. Installing the stack does not by itself make inference local.

For this study I chose **GPT-6 Luna via Codex** as a practical stand-in for the reasoning role I would test with a local model. I built a small compatible endpoint that passed model requests to Codex. The apps, data and query stack were local; **Luna inference was not**. I did not run Nemotron or compare the two models head to head, so this is not a claim of equivalent capacity, accuracy, speed or cost. The connector spent Codex quota, not a separate model API key.

## How the answers were checked

When a case is marked as a model result, the study says which attempt produced it. Where a new scenario was verified only by an independent control, it is marked as such. A dashboard screenshot documents what the mock app shows; it is not proof that the model ran that query. [Review the test notes](validation.md).
