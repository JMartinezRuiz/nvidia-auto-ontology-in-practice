# 02 — Similar-looking storage CIs, different dispositions

**Decision:** keep both records, treat the pair as a merge candidate, review reconciliation, or obtain missing evidence. Nothing is merged by this case.

## Exact entity and grain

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

## Model attempts and why the SQL differed

- **Stale catalog** ([record](omni-live.json)): no usable SQL. Do not turn this into an accuracy score or a zero-anomaly result.
- **Refreshed blind test** ([record](omni-refreshed-live.json), [SQL](omni-refreshed-live.postgresql.sql)), **75.2 s**: all four groups and asset counts matched; 3/4 dispositions. It sent every `assets < ci_count` case into “more evidence”, then tested the *same* condition in the next branch, making “merge candidate” unreachable. That wrongly tied Ledger with Reserve. This is SQL logic failure, not a lack of permission.
- **Intermediate guidance** ([record](omni-guided-live.json), [SQL](omni-guided-live.postgresql.sql)), **136.2 s**: returned zero rows with an invented class value `storage`; the actual code is `store`. Treating the text result as a negative finding would be incorrect.
- **Clarified prompt** ([record](omni-precision-live.json), [SQL](omni-precision-live.postgresql.sql)), **46.1 s**: latest active images and a real per-CI match count; 4/4 group dispositions agreed with the control. The user question clarified scope and not to invent a class filter; it did not give expected answer data, SQL, or the adjudication table.
- **Still not equivalent to the control:** the clarified SQL joins registry on manufacturer/serial but does not enforce in-service, NE and service consistency; no HAVING clause limits results to duplicate groups; its firmware lookaround is wider than the group. Both queries should be reviewed for ambiguity, source-event chronology, missing selected events and more than two CIs before adapting to larger inventory.

## Raw materials

[Attempt comparison](attempt-comparison.csv) · [Independent control SQL](independent-control.sql) · [Control rows](control-result.csv) · [CI records](configuration-items.csv) · [Published images](published-images.csv) · [Raw source observations](source-observations.csv) · [Reconciliation events](reconciliation-events.csv) · [Physical registry rows](registry-assets.csv)

[Mock app: source precedence](../screenshots/cmdb-source-precedence.png) and [Analyst Desk](../screenshots/cmdb-analyst-desk.png) show the kind of evidence maintained by the Registry, not the four-group model run. No exact-run chat screenshot was located; the four original JSON records and generated SQL are direct evidence. [Decision strip](../visuals/02-reconciliation.svg) is an explanatory graphic.
