# 03 — Was the hardware replaced, or did the CI identity split?

**Control only.** The two comparisons below were reproduced with deterministic SQLite SQL. No Auto Ontology run, chat screenshot, model latency or performance claim exists for this isolated fixture. Forge was not published to the shared registry or its PostgreSQL catalog.

## Question and expected operational action

> Two storage controllers have new CI identities but kept their hostname, network element and slot. Which was a real hardware replacement and which is an identity split? Follow discovery, physical registry, lifecycle and completed changes as of December 2, 2026 at noon UTC. Preserve the physical history and flag cases without enough evidence.

Do not merge by hostname, NE, slot, or the fact that the current CI has a newly created identity. An authorized change ticket is also insufficient unless it actually completed at the right time and the expected removed/installed units have corroborating lifecycle events.

## Reconstructing the two evidence chains

| Timestamp UTC | Forge | Shield |
| --- | --- | --- |
| Earlier observation | Dec 1 21:00: `scan-152`, TC-95-OLD, fw 8.1, RID-F91 | Dec 1 09:00: `scan-094`, TC-93-A, fw 7.9, RID-C36 |
| Change record | Dec 2 08:15: completed SIM-CHG-232: sim-inv-911 → sim-inv-912 | No supporting hardware change. |
| Lifecycle | Dec 2 08:15: sim-inv-911 retired and sim-inv-912 in service; same NE/slot/service | Same sim-inv-904; no replacement lifecycle transition. |
| Later observation | Dec 2 08:35: `scan-152`, TC-95-NEW, fw 8.1, RID-F92 | Dec 2 09:00: `scan-094`, TC-93-A, fw 8.1, RID-C37 (hostname fallback). |
| Interpretation | Verified replacement; preserve both histories. | Same hardware; review reconciliation and its fallback method. |

## Seven tables, two branches

1. Build lineage: `published_ci_images` → `cis` → `ci_reconciliation_events` → `source_asset_observations`; enrich from `physical_asset_registry` on manufacturer, serial, NE and service. Bound observations by capture ≤ decision ≤ publication ≤ cutoff.
2. Self-join consecutive captures for the same source/record key and equivalent hostname/NE/service/slot that changed both CI and identity. An anti-join passes only captures without a middle observation on that source key.
3. Match `equipment_changes` by service, NE, slot, exact old/new asset IDs, completed status, and effective time strictly after the earlier capture and at/before the next capture.
4. Join `asset_lifecycle_events` twice: old unit retired and new unit in service for the same change and timestamp. Present the logical action, do not mutate anything.
5. A different asset plus the corroborating change and lifecycle classifies as verified replacement. An identical asset and serial with firmware change and hostname fallback classifies as an identity split. Otherwise report insufficient evidence. The modeled comparison is deliberately limited to comparable known-slot pairs, not a universal inventory detector.

## Negative controls

- Change planning only → **insufficient evidence**.
- Completed change outside the observation interval → **insufficient evidence**.
- Missing outgoing unit retirement → **insufficient evidence**.

Each mutation ran in a separate in-memory savepoint and rolled back. Shield remained unchanged; both baseline values were checked again after rollback. None of these is a test of a language model.

## Reproduce and inspect

- [Exact SQL](independent-control.sqlite.sql) · [Original generator and test](original-run.py) · [Original evidence](original-evidence.md) · [Original rows](original-control.csv) · [Reproduced rows](reproduced-control.csv) · [Negative tests and outcomes](negative-control-results.csv).
- [CI rows](configuration-items.csv), [images](published-images.csv), [raw observations](source-observations.csv), [reconciliation events](reconciliation-events.csv), [physical registry rows](registry-assets.csv), [change evidence](equipment_changes.csv), [lifecycle events](asset_lifecycle_events.csv).
- For a fresh control, copy `original-run.py` and `independent-control.sqlite.sql` to a new scratch directory (name the SQL `control.sql` there), then run `python3 original-run.py`. It reads the v5 source in read-only mode, modifies a copy in memory, and writes a cloned fixture and a CSV **only** in that scratch directory. The raw slices here avoid distributing the entire synthetic store in the local dossier.
- [Illustrated sequence](../visuals/03-replacement.svg) is a diagram. [Mock app source screenshot](../screenshots/cmdb-source-precedence.png) is a real screenshot, but does **not** show the isolated Forge fixture.
