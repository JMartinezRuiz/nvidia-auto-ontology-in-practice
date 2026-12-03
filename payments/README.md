# Payments Lab

<img src="../assets/payments-router-mark.svg" width="56" height="56" alt="">

## Inside the payment router

An operator can start at the queue board to see what is waiting for validation, what has been dispatched, and what has failed. For questions about yesterday or last week, the historical replay is the better starting point. It keeps prior closes and distinguishes orders from dispatch attempts, acknowledgements and internal hand-offs.

The full replay contains 47,219 synthetic orders across SWIFT, Fedwire and FedNow, from October 19 through December 2, 2026, in Eastern Time. The three investigations below use specific slices of that history.

![Historic replay showing daily carry-in, completed orders, open orders and destination metrics](../assets/payment-router-replay.png)

*The router's historical view in a separate seven-day run. The daily totals on this screen include all orders for each day, not just the carryover cohort analyzed in case 2.*

### What is stored where?

| Table or view | What it represents |
| --- | --- |
| `payment_orders` | One business payment order, including its direction and rail. |
| `received_original_payment_messages` and `dispatched_original_payment_messages` | The original message evidence for each direction. The outbound view carries the first actual dispatch date. |
| `network_dispatches` | A query view for dispatch and response facts. The source system stores attempts and network responses separately. |
| `daily_closings` and `order_closing_snapshots` | When the close report ran, and how each order was classified at close. |
| `payment_returns` | Return documents associated with the original order and dispatch. |

The weekly report combines two direction-specific paths. The closing investigation instead joins on order ID across reporting days, then follows dispatch evidence to the time of the close.

## 1. Weekly SWIFT volume by payment family

**Business question:** How many payments did we receive and send by original type from November 23 through 29?

The question sounds like a volume report, but the first choice is what counts as a payment. If the same order was sent twice, we still want one payment in the report.

1. **Choose the unit:** one distinct payment order, not one message or delivery attempt.
2. **Find the original type:** join the order to the original message received on SWIFT for inbound traffic and to the original message actually dispatched on SWIFT for outbound traffic. Do not infer sent traffic from an inbound-only source.
3. **Apply the date consistently:** use the inbound receipt date and the first actual outbound dispatch date, both on the lab's Eastern Time business calendar. Include November 23 through 29. Exclude acknowledgement and status messages, returns and duplicate attempts from the population.
4. **Read the result:** the run returned four rows, one per type and direction. The UI pivoted them to two rows and charted the directions side by side.

| Family | Received | Sent | Total |
| --- | ---: | ---: | ---: |
| `pacs.008` | 292 | 517 | **809** |
| `pacs.009` | 53 | 197 | **250** |
| **Total** | **345** | **714** | **1,059** |

The captured run returned versioned types. I grouped its verified rows to the base `pacs.NNN` family and sorted by total here; there is one version per family in this slice. This is not a list of every type SWIFT supports. [Result rows](swift-weekly-results.csv).

<details>
<summary>See the generated SQL in the lab chat</summary>
<img src="../assets/swift-weekly-sql.png" width="650" alt="The same SWIFT question in progress, with the SQL panel open">
</details>

---

## 2. Monthly SWIFT and Fedwire audit

> How many SWIFT and Fedwire payment orders did we receive and send in each observed month? Use the first original receipt or actual dispatch, as appropriate. Reconcile the result with the router records and label incomplete months.

**What makes it harder.** This is two directions and two networks over three calendar buckets. A delayed outbound payment belongs to the month of dispatch, not necessarily the month its instruction arrived. Retry and return documents are not new original orders. The controls use Eastern Time and the replay window October 19 through December 2, 2026.

| Month and coverage | Network | Received | Sent | Total |
| --- | --- | ---: | ---: | ---: |
| Oct 19–31 · partial | Fedwire | 1,125 | 2,171 | 3,296 |
| Oct 19–31 · partial | SWIFT | 742 | 1,562 | 2,304 |
| **Nov 1–30 · full** | Fedwire | 1,972 | 4,367 | **6,339** |
| **Nov 1–30 · full** | SWIFT | 1,544 | 3,143 | **4,687** |
| Dec 1–2 · partial | Fedwire | 226 | 456 | 682 |
| Dec 1–2 · partial | SWIFT | 140 | 292 | 432 |

**November: 11,026 orders.** The observed period totals 17,740. The router's raw receipt/dispatch records and the original-message views gave the same six rows. Difference: **zero**. [Independent result export](monthly-audit-control.csv).

**Model check:** NVIDIA Auto Ontology returned all six rows, matching the independent control in this run (104.85 seconds end to end). [Exact prompt and observed model rows](monthly-audit-model-run.json).

![November-only audit chart comparing received and sent payment orders for Fedwire and SWIFT](../assets/payment-monthly-audit.svg)

*The chart uses the complete November bucket. The table keeps the October and December slices visible but does not compare them as if they were full months.*

![Payments Router detail in the historical replay, with daily control totals and the selected date](../assets/payments-close-detail.png)

*The router screen shows its original business-day reports, not the SWIFT/Fedwire audit output. The audit table above is calculated from individual receipts and dispatches.*

---

## 3. Partial returns after reported settlement

**Business question:** Which payments appeared open at a prior close, then had partial returns after reported settlement?

Link the close snapshots, order, qualifying dispatch, first business response and return documents. Require `SETTLEMENT_REPORTED` on the same dispatch before the return. Count earlier open closings and return documents separately before aggregating, so two closing rows do not multiply two return documents. Keep currencies separate.

| Rail | Currency | Earlier open closes | Return documents | Returned | Principal | Not returned |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| SWIFT | USD | 2 | 2 | 980.20 | 1,470.31 | **490.11** |
| SWIFT | EUR | 1 | 2 | 853.32 | 1,280.00 | **426.68** |

**Check:** 2/2 rows and 14/14 values matched the source-table control. The generated query used UTC for the month boundary; it did not affect these rows. A production calendar would need an explicit timezone rule.

---

## Appendix: What was still open at the next close?

**Business question:** Which orders carried over from November 29, and what were we still waiting for at the next close?

Imagine taking over the open queue at the end of the day. An order that never left the router points you somewhere different from an order already accepted by the network. To separate them, we have to reconstruct what was known when the second closing report was generated.

1. Compare closing snapshots by **order ID** to identify the qualifying carry-in cohort and its November 30 close state.
2. Link the orders to dispatch attempts on the **same payment rail**. Keep orders that never dispatched.
3. Match technical acknowledgements and the first business response to each dispatch. Count distinct orders at each stage, using the **actual report timestamp** as the cutoff so a later response does not rewrite the picture at close.
4. Compare the six returned rail/status rows against independently written PostgreSQL controls on the source tables.

| November 30 outcome | FedNow | Fedwire | SWIFT | Total |
| --- | ---: | ---: | ---: | ---: |
| Completed | 13 | 34 | 66 | **113** |
| Still open | 9 | 2 | 33 | **44** |
| **Carried in** | **22** | **36** | **99** | **157** |

The **44 open orders** break down into **8 without a matching dispatch**, **6 dispatched without a technical ACK or first business response by the cutoff**, and **30 with both**. All 30 were SWIFT and the first business response was `ACCEPTED`. That is not settlement confirmation. The breakdown separates orders that had not left the router from those that had reached the network.

**Check:** 6/6 rows and 36/36 values matched. The model added an unnecessary order-ID prefix filter, which did not change the result on this dataset. It should not be copied into a reporting control. [Returned rows and independent reference](close-carryover-comparison.csv).

[Back to the overview](../) · [Full validation notes](../validation.md)
