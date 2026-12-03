#!/usr/bin/env python3
"""Challenge exact model SQL for three cases in disposable PostgreSQL.

Requires a running Docker engine and the already-downloaded pgvector/pgvector:0.8.7-pg17
image. Uses no network, mounts, live credentials, model calls, or lab services.
"""
import csv
import io
import json
import subprocess
import time
from pathlib import Path

EVIDENCE = Path(__file__).resolve().parents[1]
ROOT = EVIDENCE / "cmdb/02-reconciliation"
NATIVE = EVIDENCE / "native-captures/cmdb/02-reconciliation"
IMAGE = "pgvector/pgvector:0.8.7-pg17"
TABLES = {
    "configuration-items": "cis",
    "published-images": "published_ci_images",
    "registry-assets": "physical_asset_registry",
    "reconciliation-events": "ci_reconciliation_events",
    "source-observations": "source_asset_observations",
}


def quoted(value):
    return "'" + value.replace("'", "''") + "'" if value else "NULL"


def prepare(schema):
    statements = ["CREATE SCHEMA " + schema + ";"]
    for filename, table in TABLES.items():
        with (ROOT / f"{filename}.csv").open(newline="") as file:
            rows = csv.reader(file)
            fields = next(rows)
            columns = ", ".join('"' + name.replace('"', '""') + '" text' for name in fields)
            statements.append(f"CREATE TABLE {schema}.{table} ({columns});")
            tuples = ", ".join("(" + ", ".join(map(quoted, row)) + ")" for row in rows)
            statements.append(f"INSERT INTO {schema}.{table} VALUES {tuples};")
    return "\n".join(statements)


def trimmed(rows):
    result = {}
    for row in rows:
        key = (row["hostname"], row["ne_code"])
        if key in result:
            raise ValueError(f"Duplicate reconciliation group: {key}")
        result[key] = (int(row["ci_count"]), int(row["assets"]),
                       row["recommendation"].split(":", 1)[0])
    return result


def payment_weekly(sql):
    # Minimal projections with the published column/clock semantics.
    sql("""
    CREATE SCHEMA ontology_payments_month;
    SET search_path TO ontology_payments_month;
    CREATE TABLE orders(order_id text PRIMARY KEY, intake_at timestamptz, direction text);
    CREATE VIEW payment_orders AS SELECT order_id, direction,
        (intake_at AT TIME ZONE 'America/New_York')::date AS received_date_et FROM orders;
    CREATE TABLE received_original_payment_messages(
        order_id text, message_type text, received_rail text, captured_at timestamptz);
    CREATE TABLE dispatched_original_payment_messages(
        order_id text, message_type text, dispatched_rail text, first_dispatch_date_et date);
    INSERT INTO orders VALUES
        ('across-start', '2026-11-23 04:59:00+00', 'IN'),
        ('across-end',   '2026-11-30 04:59:00+00', 'IN');
    INSERT INTO received_original_payment_messages VALUES
        ('across-start', 'pacs.008.001.08', 'swift', '2026-11-23 05:01:00+00'),
        ('across-end',   'pacs.008.001.08', 'swift', '2026-11-30 05:01:00+00');
    """)
    name = EVIDENCE / "payments/01-weekly-swift/raw/generated-as-observed.sql"
    model = name.read_text().strip().rstrip(";")
    date_expr = "(r.captured_at AT TIME ZONE 'America/New_York')::date"
    assert model.count("p.received_date_et") == 2
    guarded = model.replace("p.received_date_et", date_expr)
    expected = [{"type": "pacs.008.001.08", "direction": "received", "payment_count": "1"}]
    assert sql(model) == sql(guarded) == expected
    # Expose constituent IDs while retaining the whole CTE used by each statement.
    def ids(query):
        return [r["order_id"] for r in sql(query.split("\nSELECT message_type AS type", 1)[0]
                 + "\nSELECT order_id FROM payment_types ORDER BY order_id;")]
    assert ids(model) == ["across-end"] and ids(guarded) == ["across-start"]
    print("SWIFT boundary: both aggregates report one payment; intake selects across-end, first receipt selects across-start.")


def payment_returns(sql):
    sql("""CREATE SCHEMA ontology_payments_qa;
    SET search_path TO ontology_payments_qa;
    CREATE TABLE payment_returns (
        return_id int, order_id text, currency text, returned_minor_units int,
        dispatch_key text, received_at timestamptz);
    CREATE TABLE network_dispatches (
        dispatch_key text, order_id text, dispatched_at timestamptz,
        first_business_status text, first_business_response_at timestamptz);
    CREATE TABLE payment_orders (
        order_id text, currency text, icn text, rail text, principal_minor_units int);
    CREATE TABLE order_closing_snapshots (order_id text, close_state text, business_date date);
    CREATE TABLE daily_closings (business_date date, report_at timestamptz);
    INSERT INTO payment_orders VALUES ('challenge-order','USD','SYN-CHALLENGE','swift',10000);
    INSERT INTO daily_closings VALUES ('2026-10-29','2026-10-30 03:59:59+00');
    INSERT INTO order_closing_snapshots VALUES ('challenge-order','OPEN','2026-10-29');
    INSERT INTO network_dispatches VALUES
        ('D1','challenge-order','2026-10-31 18:00:00+00','SETTLEMENT_REPORTED','2026-10-31 18:00:01+00');
    INSERT INTO payment_returns VALUES ('1','challenge-order','USD',4000,'D1','2026-11-03 21:00:00+00');
    """)
    model = (EVIDENCE / "payments/03-partial-returns/raw/generated-as-observed.sql").read_text().strip().rstrip(";")
    # This is a two-predicate challenge to the original *scoped view query*;
    # it is not the independent lab query over the raw router relations.
    guarded = model.replace(
        "TIMESTAMPTZ '2026-11-01 00:00:00+00'", "TIMESTAMPTZ '2026-11-01 00:00:00 America/New_York'",
    ).replace(
        "TIMESTAMPTZ '2026-12-01 00:00:00+00'", "TIMESTAMPTZ '2026-12-01 00:00:00 America/New_York'",
    ).replace(
        "WHERE oc.open_closings > 0",
        "WHERE oc.open_closings > 0 AND rs.returned_minor_units > 0 AND rs.returned_minor_units < o.principal_minor_units",
    )
    assert guarded != model

    def run(query, mutation=""):
        result = sql(f"BEGIN; SET LOCAL search_path TO ontology_payments_qa; "
                     f"{mutation}\n{query};\nROLLBACK;")
        return [int(row["returned_minor_units"]) for row in result]

    assert run(model) == run(guarded) == [4000]
    print("Payments baseline: original and two-guard SQL agree on one partial return.")
    mutations = [
        ("Full principal refunded", "UPDATE payment_returns SET returned_minor_units=10000;",
         [10000]),
        ("Inside November UTC, before November ET",
         "UPDATE payment_returns SET received_at='2026-11-01 02:30:00+00';",
         [4000]),
    ]
    for name, mutation, expected in mutations:
        assert run(model, mutation) == expected
        assert run(guarded, mutation) == []
        print(f"{name}: original SQL {expected}; ET and partial-only guards return no order.")
    assert run(model) == run(guarded) == [4000]
    print("Both Payments mutations rolled back; baseline still matches.")


def main():
    container = subprocess.check_output(
        ["docker", "run", "--pull=never", "--detach", "--rm", "--network", "none",
         "--tmpfs", "/var/lib/postgresql/data", "--env", "POSTGRES_HOST_AUTH_METHOD=trust",
         IMAGE], text=True,
    ).strip()
    args = ["docker", "exec", "-i", container, "psql", "-X", "-q", "--csv",
            "-v", "ON_ERROR_STOP=1", "-U", "postgres", "-d", "postgres"]

    def sql(query):
        result = subprocess.run(args, input=query, text=True, capture_output=True, check=False)
        if result.returncode:
            raise RuntimeError(result.stderr)
        return list(csv.DictReader(io.StringIO(result.stdout)))

    try:
        for _ in range(80):
            probe = subprocess.run(
                ["docker", "exec", container, "pg_isready", "-h", "127.0.0.1", "-U", "postgres"],
                capture_output=True,
            )
            if probe.returncode == 0:
                break
            time.sleep(.25)
        else:
            raise RuntimeError("Disposable PostgreSQL did not start.")

        schema = "ontology_cmdb"
        sql(prepare(schema))
        model = (NATIVE / "model.sql").read_text().strip().rstrip(";")
        control = (ROOT / "independent-control.sql").read_text().strip().rstrip(";")
        # Run the portable control's unchanged expressions in PostgreSQL with a transaction-local search path.
        def run(query, mutation=""):
            return trimmed(sql(f"BEGIN; SET LOCAL search_path TO {schema}; "
                               f"{mutation}\n{query};\nROLLBACK;"))

        with (ROOT / "control-result.csv").open(newline="") as file:
            expected = trimmed(csv.DictReader(file))
        rows = json.loads((NATIVE / "run.json").read_text())["rows"]
        captured = trimmed(rows)
        harbor = next(row for row in rows if row["hostname"] == "harbor-array-01")
        second_ne = {**harbor, "ne_code": "SIM-NE-100"}
        assert len(trimmed([second_ne, *rows])) == len(captured) + 1
        try:
            trimmed([harbor, *rows])
        except ValueError:
            pass
        else:
            raise AssertionError("Exact duplicate group was not caught")
        assert run(model) == run(control) == captured == expected
        print("Baseline: model SQL, native capture and independent control match all four groups.")
        tests = [
            ("One CI remains", "UPDATE cis SET status='inactive' WHERE id='ci-storage-a18';",
             ("harbor-array-01", "SIM-NE-370"), (1, 1, "more evidence"), None),
            ("Other CI is not production",
             "UPDATE cis SET environment_id='development' WHERE id='ci-storage-a18';",
             ("harbor-array-01", "SIM-NE-370"), (2, 2, "keep separate"), None),
            ("Matching asset was retired",
             "UPDATE physical_asset_registry SET lifecycle_state='retired' WHERE asset_id='sim-inv-903';",
             ("ledger-array-02", "SIM-NE-421"), (2, 1, "merge candidate"), (2, 0, "more evidence")),
            ("Matching serial is registered to a different NE",
             "UPDATE physical_asset_registry SET ne_code='SIM-NE-999' WHERE asset_id='sim-inv-903';",
             ("ledger-array-02", "SIM-NE-421"), (2, 1, "merge candidate"), (2, 0, "more evidence")),
            ("Matching serial is registered to a different service",
             "UPDATE physical_asset_registry SET service_id='svc-pmt-prd' WHERE asset_id='sim-inv-903';",
             ("ledger-array-02", "SIM-NE-421"), (2, 1, "merge candidate"), (2, 0, "more evidence")),
        ]

        for name, mutation, group, got_model, got_control in tests:
            a, b = (run(query, mutation).get(group) for query in (model, control))
            assert (a, b) == (got_model, got_control), (name, a, b)
            print(f"{name}: exact model SQL {a}; independent control {b or 'no qualifying group'}.")
        assert run(model) == run(control) == expected
        print("All five CMDB mutations rolled back; the four-group baseline still matches.")
        payment_returns(sql)
        payment_weekly(sql)
    finally:
        subprocess.run(["docker", "stop", "-t", "1", container], stdout=subprocess.DEVNULL, check=True)


if __name__ == "__main__":
    main()
