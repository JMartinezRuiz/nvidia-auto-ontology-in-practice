# Evidence provenance

| Dossier location | Source artifact on the Mac mini |
|---|---|
| Native weekly chat captures and exact primary run | Lab Workbench `qa-native/linkedin-demo/payments-9.json` and `payments-9-native-*.png`; the case-study repo also preserved presentation crops of the table and SQL. |
| Extra weekly alternative | Lab Workbench `qa-native/linkedin-demo/payments-8.json`; not pooled with primary. |
| Original monthly model and two independent aggregate controls | Preserved monthly audit bundle: `live-evidence.json`, `model-response-private.txt`, `control.sql` and `view.sql` with their two CSVs. |
| Original partial-return model and controls | Studio Month `qa/cross-table-evaluation/02-returns-sse.json`, view-control and physical source controls. |
| App screenshots | Case-study repo `assets/`; originals retained unchanged. Not exact model evidence for cases 02/03. |
| Schema definitions | Monthly replay `db/` and NVIDIA lab QA views. SQL references only; do not apply indiscriminately. |
| Fresh control and reexecution CSVs | Dossier SQL run with Docker/PostgreSQL read-only against separate scoped replay DBs. |
| Reconstructed charts, sheets and screenshots | Generated entirely from fresh verified data using local Python, SVG, HTML and headless Chrome. No model inference/image generation. |

Source reference names above are not share links. Check coexistence and date range before comparing newer lab data against any of these frozen results. The corresponding case-study base had Git commit `566bec0`; the original fuller working copy remains local; this repository contains a reviewed export.
