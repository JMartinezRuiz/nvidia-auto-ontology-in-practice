# Advanced CMDB control: hardware replacement or identity split?

**Proposed analyst question:** Two storage controllers have new CI identities but kept their hostname, network element and slot. Which was a real hardware replacement and which is an identity split? Follow the discovery records, physical registry, lifecycle and completed changes as of December 2, 2026 at noon UTC. Keep different units separate and flag cases without enough evidence to confirm a replacement.

| Group | Before | After | Independent evidence | Control classification |
| --- | --- | --- | --- | --- |
| Forge | Dec 1, 21:00 UTC · TC-95-OLD · firmware 8.1 · RID-F91 | Dec 2, 08:35 UTC · TC-95-NEW · firmware 8.1 · RID-F92 | Completed change at 08:15 UTC records the old unit retired and the new unit in service in the same slot. | Verified replacement; preserve distinct physical history. |
| Shield | Dec 1, 09:00 UTC · TC-93-A · firmware 7.9 · RID-C36 | Dec 2, 09:00 UTC · TC-93-A · firmware 8.1 · RID-C37 | Same scanner key and serial; the new identity was created by hostname fallback. No evidence of a hardware change. | Same hardware; review the identity split. |

## Verification boundaries

- Tested against an isolated in-memory SQLite copy of the synthetic CMDB. The Forge evidence was added only to that copy, not to the shared CMDB or its published catalog.
- Separate change records and lifecycle events corroborate what the scanners reported. A changed serial does not prove replacement by itself. The checks reject a planned change, an event outside the observation window, and a missing retirement record.
- The control walks seven tables: published CI images, CIs, reconciliation events, scanner observations, physical inventory, change records and lifecycle events. It compares successive captures for known slots, not an exhaustive search for every ambiguous or missing source record.
- Both cases and all three negative checks passed the deterministic control. The expanded two-case comparison was **not run through NVIDIA Auto Ontology**. This is evidence for the next experiment, not a claim about model accuracy or recommended automatic merges.
