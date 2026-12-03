# CMDB Lab

<img src="../assets/cmdb-registry-mark.svg" width="56" height="56" alt="">

## Inside the configuration registry

The registry is the starting point for an analyst trying to understand where an application runs and what it depends on. Its machine inventory shows 504 synthetic machines across production, preproduction, development and recovery. The Analyst Desk gives the analyst dated evidence to check when a record does not tell the full story.

![CMDB Lab Analyst Desk showing observed traffic, change, recovery and discovery evidence registers](../assets/cmdb-analyst-desk.png)

*[See the machine inventory](../assets/cmdb-inventory.png). The desk and inventory are part of the mock CMDB; the NVIDIA Auto Ontology chat shown later is a separate interface.*

A configuration item (CI) is the CMDB's record of an asset, application or service. A physical controller and the record that describes it are two different things. That distinction drives the first case.

### What is stored where?

| Table or group | What it represents |
| --- | --- |
| `cis` and `published_ci_images` | Configuration items and their published attributes at a point in time. |
| `source_asset_observations` | Raw source records such as scanner hostname, manufacturer, serial and firmware. |
| `ci_reconciliation_events` | The match, creation or unresolved event that links an observation to a published identity. |
| `physical_asset_registry` | Registered hardware, lifecycle, service and internal network element identifiers. |
| Applications, services, links, backup jobs, recovery evidence and policy | The records used to compare a successful backup with the age of the latest successful restore test. |

The duplicate test starts with a published image, follows the selected reconciliation event to the source record, then cross-checks the physical identity. It does not treat equal hostnames as a join key for physical hardware.

## 1. Count the service instances

> How many service instances are in the synthetic snapshot, across all environments and statuses?

**42 instances.** The check is deliberately small: a single application can be delivered by separate production, development and recovery instances. Counting portfolio entries would answer a different question. The NVIDIA Auto Ontology response matched the independent control. The lab UI shows how several rows of Customer Portal map to the same application, Front Desk Deluxe.

![Service instances in CMDB Lab, with environment, status and parent application](../assets/cmdb-services.png)

---

## 2. Same hostname and NE, different decisions

**Business question:** When two storage CIs have the same hostname and internal network element identifier (NE), which would you merge?

Start with two records that look alike, then follow each back to its evidence. The useful question is not whether the names match, but whether both records can be tied to the same physical unit.

1. Start from the latest **published CI images** at the December 2, 2026, 12:00 UTC snapshot.
2. Trace each image to its **source observation**. Discovery supplies fields such as hostname, serial and firmware; NE is an internal value supplied by the physical registry.
3. Check the **physical registry** for distinct controllers, confirmed matches and missing evidence.
4. Check the **reconciliation events** to see whether an observed change caused a new identity to be created. Propose a disposition; do not automatically merge records.

| Synthetic group | What the evidence showed | Recommended disposition |
| --- | --- | --- |
| Harbor | Two independently verified physical controllers share the hostname and NE. | Keep separate |
| Ledger | Two published CIs map to the same confirmed physical asset. | Candidate for merge |
| Shield | A firmware change was followed by a new CI identity for the same source asset. | Review reconciliation |
| Reserve | One side lacks enough evidence to confirm a physical match. | Request more evidence |

**What the test showed:** the first run with an updated catalog found all four groups and matched the physical-asset counts, but got only **3/4 dispositions**. It treated the Ledger asset count as missing evidence rather than checking the match per CI. A subsequent run returned no rows after inventing a class code. With clearer instructions on scope and what constituted evidence, the next run matched **4/4**, without receiving the control query or expected outputs. [Attempt-by-attempt comparison](reconciliation-comparison.csv).

A correct result here does not establish every lifecycle or service-consistency rule. In particular, neither a missing serial nor matching display fields are sufficient grounds to merge.

---

## 3. Replacement or identity split?
**Audit question:** Two storage controllers have new CI identities but kept their hostname, network element and slot. Which was a real hardware replacement and which is an identity split? Follow the discovery records, physical registry, lifecycle and completed changes as of December 2, 2026 at noon UTC. Keep different units separate and flag cases without enough evidence to confirm a replacement.

| Group | Before | After | Independent evidence | Control classification |
| --- | --- | --- | --- | --- |
| Forge | Dec 1, 21:00 UTC · TC-95-OLD · firmware 8.1 · RID-F91 | Dec 2, 08:35 UTC · TC-95-NEW · firmware 8.1 · RID-F92 | Completed change at 08:15 UTC records the old unit retired and the new unit in service in the same slot. | Verified replacement; preserve distinct physical history. |
| Shield | Dec 1, 09:00 UTC · TC-93-A · firmware 7.9 · RID-C36 | Dec 2, 09:00 UTC · TC-93-A · firmware 8.1 · RID-C37 | Same scanner key and serial; the new identity was created by hostname fallback. No evidence of a hardware change. | Same hardware; review the identity split. |

[Download the two synthetic control rows](hardware-change-control.csv).

### Verification boundaries

- Tested against an isolated in-memory SQLite copy of the synthetic CMDB. The Forge evidence was added only to that copy, not to the shared CMDB or its published catalog.
- Separate change records and lifecycle events corroborate what the scanners reported. A changed serial does not prove replacement by itself. The checks reject a planned change, an event outside the observation window, and a missing retirement record.
- The control walks seven tables: published CI images, CIs, reconciliation events, scanner observations, physical inventory, change records and lifecycle events. It compares successive captures for known slots, not an exhaustive search for every ambiguous or missing source record.
- Both cases and all three negative checks passed the deterministic control. The expanded two-case comparison was **not run through NVIDIA Auto Ontology**. This is evidence for the next experiment, not a claim about model accuracy or recommended automatic merges.

![CMDB Analyst Desk showing separate raw source observations and their precedence](../assets/cmdb-source-precedence.png)

*Example of what source-level evidence looks like in the mock app. The isolated Forge fixture is not shown in this screen.*

---

## Appendix: A recent backup is not a recent restore test

**Business question:** Which live production application needs follow-up even though its backups are current?

The investigation crosses six tables, from live application and service inventory through backup jobs, recovery evidence and service-specific policy. It checks successful backups and successful restore tests independently at the same cutoff.

**Penny Witness** had a successful backup on December 2, but its latest successful restore was September 1: **92 whole days**, against a 60-day policy. **Always Monday Pay** was at **20 days** in the comparison. The finding is to schedule or verify a restore test, not declare the backup broken.

<img src="../assets/cmdb-restore-age.png" width="640" alt="Auto Ontology chat comparing successful restore age for two synthetic applications">

*Capture of the restore-age comparison in the lab chat. The overdue policy check was verified separately against PostgreSQL.*

![Backup and restore evidence register with activity timestamps and individual policy limits](../assets/cmdb-restore-evidence.png)

[Back to the overview](../) · [Full validation notes](../validation.md)
