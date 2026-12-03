# NVIDIA Auto Ontology — local evidence dossier

Working material for a later case-study edit. **Private-repository evidence export**; the compact README remains unchanged. All lab records are synthetic. This dossier prioritizes auditable SQL and provenance over a polished narrative.

## Start here

- [Screenshot guide by case](../EXTENDED.md#screenshot-guide): live status, generated SQL, results, and mock-app context.

- [Payments investigations](payments/): three progressively difficult cases — weekly SWIFT by original family/direction; monthly SWIFT/Fedwire audit; partial returns after reported settlement.
- [CMDB companion evidence](cmdb/): inventory grain, reconciliation duplicates, and the harder replacement versus identity-split scenario. The last is a control fixture, not a new Auto Ontology model result.
- [NVIDIA Auto Ontology internals](technical/01-runtime-and-query-lifecycle.md): service boundaries, catalog/semantic steps, model tools, SQL execution, API/SSE and the Codex connector.
- [Physical database layout and reproduction](technical/02-database-layout-and-reproduction.md): live app stores vs approved query sources, join keys, timing, permissions and control methodology.
- [Independent validation and failure cases](checks/README.md): scoped SQL reruns, portable controls, and eight small counterexamples to the generated SQL.
- [Architecture explicitly showing the databases](diagrams/architecture-databases.svg). The editable SVG is hand-drawn; the PNG version is a render of the same diagram.
- `schema/`: source DDL/projections and CSV column/relationship inventories. `shared-captures/`: original app screenshots retained as context, not substitutes for execution captures.

Read the case provenance before reusing any screenshot or number. Payment proof does not all come from one replay: the full monthly audit and the short return fixture are separate. Preserve the scenario window/snapshot and note whether the figure is an authentic capture or a chart reconstructed from verified rows. Fields representing access tokens, system credentials and live app connections are deliberately not bundled.

The original documentation on the Mac was at revision `566bec0` when preparation started. Upstream technical descriptions are pinned to NVIDIA Auto Ontology v1.3.0. The checksum inventory is for file integrity; it does not prove that a given case ran. A case's recorded artifacts and controls are the evidence.
