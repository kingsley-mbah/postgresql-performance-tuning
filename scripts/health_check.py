"""Small read-only PostgreSQL health snapshot. No SQL text or credentials printed."""
import argparse
import json
import math

ACTIVITY_SQL = """
SELECT current_setting('max_connections')::integer AS max_connections,
       count(*) FILTER (WHERE backend_type='client backend') AS client_backends,
       count(*) FILTER (WHERE backend_type='client backend' AND datname=current_database()
                           AND state='idle in transaction') AS idle_in_transaction,
       count(*) FILTER (WHERE backend_type='client backend' AND datname=current_database()
                           AND wait_event_type='Lock' AND pid<>pg_backend_pid()) AS lock_waiters
FROM pg_stat_activity
"""
DATABASE_SQL = """
SELECT deadlocks, temp_bytes, xact_commit, xact_rollback
FROM pg_stat_database WHERE datname=current_database()
"""


def assess(snapshot, connection_warn_pct=80.0, idle_warn_count=5):
    if not math.isfinite(connection_warn_pct) or not 0 < connection_warn_pct <= 100 or idle_warn_count < 1:
        raise ValueError("Invalid warning thresholds")
    capacity = snapshot["max_connections"]
    if capacity <= 0 or any(snapshot[key] < 0 for key in
                           ("client_backends", "idle_in_transaction", "lock_waiters")):
        raise ValueError("Invalid activity snapshot")
    pct = 100.0 * snapshot["client_backends"] / capacity
    warnings = []
    if pct >= connection_warn_pct:
        warnings.append("Client backend count near configured connection capacity; check reserved slots and pools")
    if snapshot["idle_in_transaction"] >= idle_warn_count:
        warnings.append("Idle-in-transaction count exceeds example threshold")
    if snapshot["lock_waiters"] > 0:
        warnings.append("Lock waits observed; inspect blockers and transaction age")
    return {"client_backends_pct_of_max": round(pct, 2), "warnings": warnings}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--connection-warn-pct", type=float, default=80)
    parser.add_argument("--idle-warn-count", type=int, default=5)
    args = parser.parse_args()
    try:
        import psycopg
        from psycopg.rows import dict_row
    except ImportError:
        parser.error("Install psycopg using your approved package management process")
    try:
        # libpq environment/service file supplies connection metadata securely.
        # This script does not accept passwords or log DSNs.
        with psycopg.connect("", autocommit=True, connect_timeout=5,
                             options="-c statement_timeout=5000 -c default_transaction_read_only=on",
                             row_factory=dict_row) as conn:
            with conn.cursor() as cur:
                cur.execute(ACTIVITY_SQL)
                snapshot = dict(cur.fetchone())
                cur.execute(DATABASE_SQL)
                database = dict(cur.fetchone())
        report = assess(snapshot, args.connection_warn_pct, args.idle_warn_count)
        report.update(activity=snapshot, database_counters=database,
                      note="Thresholds are examples; database counters are cumulative, not interval rates.")
        print(json.dumps(report, indent=2))
    except (ValueError, psycopg.Error) as exc:
        parser.error(f"Health check failed ({type(exc).__name__}); verify authorization and connection settings")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
