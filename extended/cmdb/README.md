# CMDB Registry — local evidence dossier

**Scope:** synthetic CMDB v5, not a live enterprise CMDB. Primary cutoff where applicable: **2026-12-02 12:00 UTC**. This is source material for documentation, not an upstream contribution or an automatic merge procedure.

| Case | Evidence grade | Read first | Result |
| --- | --- | --- | --- |
| 01 · Service inventory | Actual Auto Ontology response + deterministic control | [Walkthrough](01-inventory/README.md) | 42 service instances; 22 portfolio applications is a different quantity. |
| 02 · Duplicate-looking storage CIs | Four recorded attempts + independently reproduced control | [Walkthrough](02-reconciliation/README.md) | First valid run 3/4 dispositions, next 0 rows, clarification 4/4. |
| 03 · Replacement vs. identity split | **Control only**, isolated in-memory SQLite | [Walkthrough](03-replacement-control/README.md) | Forge replacement; Shield identity split. Three negative controls pass. Not tested with Auto Ontology. |
| Appendix · Recovery | Actual recovery chat screenshots + stored replies | [Walkthrough](appendix-recovery/README.md) | Penny Witness 92 whole days vs 60; Always Monday Pay 20 days in the refined comparison. |

## Store, source catalog, and UI boundaries

- The mock Registry uses a synthetic SQLite operational snapshot; a separately published PostgreSQL schema, `ontology_cmdb`, is the model's scoped query surface. A SQLite count does not prove what an engine inferred or executed; the recorded PostgreSQL model SQL and rows are retained separately.
- The synthetic snapshot has 694 configuration items, 504 machines, 1,066 directed relations, 42 services and 22 business applications. The service count includes every environment and state; the asset investigations intentionally restrict scope.
- The registered PostgreSQL source account can `SELECT` the approved tables; it does not grant write access, DDL, temporary tables, or permission to merge CIs. Catalog prompts supplied short definitions, not the answers. The recorded reconciliation inventory after re-ingestion had 27 tables; compilation alone did not discover four newly registered tables.
- Workbench/native Auto Ontology response evidence and Registry application screenshots are separate. The deterministic controls never call a model. Some captured API replies prove a model run but do not have a corresponding saved GUI screenshot.
- The [SQLite DDL extract](reproduce/source-schema-extract.sqlite.sql) is a subset for reading keys and constraints, not a self-contained deploy script. Per-case CSVs are row-level slices, not whole inventories, except the 42 service instances. Empty CSV cells can represent SQL NULL. The [manual provenance register](source-provenance.tsv) identifies original byte-preserved files; the [checksums](SHA256SUMS) cover the entire delivered bundle other than the checksum list.

## Source and playback

For an offline check using only this folder, run `python3 reproduce/verify-portable.py`. It rebuilds only the needed evidence tables in memory from the CSVs, re-runs Cases 1–3 and checks all three Case 3 negatives. It does not rerun Auto Ontology; see [the captured verification result](reproduce/control-validation.txt).

`python3 reproduce/export.py` reruns the scoped read-only exports and control assertions on this workstation. It expects the existing synthetic CMDB, QA artifacts, and isolated Case 03 fixture referenced in the script, and does not redeploy anything. For fresh in-memory reproduction of Case 03 with local v5, see its walkthrough. SVGs under [visuals](visuals/) are purpose-built illustrations of the results, **not screenshots**. Original captures are under [screenshots](screenshots/).
