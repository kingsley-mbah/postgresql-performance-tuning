# PostgreSQL performance tuning and troubleshooting

A personal PostgreSQL 17 engineering lab for investigating slow SQL, index choices, lock contention, autovacuum, connection saturation, and production-style incident response. It uses synthetic data (one million orders by default). No production query text, credentials, or fabricated benchmark results are included.

## Architecture

```mermaid
flowchart LR
    APP["Synthetic workload / pgbench"] --> PG["PostgreSQL 17"]
    PG --> PLAN["EXPLAIN ANALYZE / BUFFERS"]
    PG --> STATS["Statistics and wait events"]
    PG --> LOCK["Blocking and deadlocks"]
    PLAN --> REVIEW["Measured change → retest"]
    STATS --> REVIEW
    LOCK --> REVIEW
```

## Run locally

Use a disposable PostgreSQL 17 instance with the `psql` and optionally `pgbench` clients installed. Connect via an approved libpq service/profile or environment configuration and secure authentication; never put a password in the command line or source control. The scripts that mutate data require a database named **perf_lab**. Do not run them in a shared database.

Optional Docker Compose for a local-only database:
```bash
# Copy .env.example to .env, replace the placeholder with your own password.
cp .env.example .env
# Edit it privately before continuing.
docker compose up -d
# Connect using psql -h 127.0.0.1 -p 55432 -U postgres -d perf_lab
# Supply password via secure client prompt or approved credential store.
export PGHOST=127.0.0.1 PGPORT=55432 PGUSER=postgres
```

If using a different disposable PostgreSQL installation, create the database `perf_lab` first. Set your client environment to connect to it:
```bash
export PGDATABASE=perf_lab
mkdir -p results
psql -X -v ON_ERROR_STOP=1 -v rows=1000000 -f sql/00_setup.sql

# Save the same query plan before and after the proposed index.
psql -XAtq -v ON_ERROR_STOP=1 -f sql/01_lookup_plan.sql > results/before.json
psql -X -v ON_ERROR_STOP=1 -f sql/02_add_index.sql
psql -XAtq -v ON_ERROR_STOP=1 -f sql/01_lookup_plan.sql > results/after.json
python scripts/compare_plans.py results/before.json results/after.json
```

Use `-v rows=100000` for a smaller rehearsal. Run setup **once** on a fresh database. The benchmark query is constant, but the chosen plan and elapsed times depend on data and runtime. Repeat measurements and compare buffers and row estimates in addition to elapsed time; do not claim a single test demonstrates a universal improvement.

## Lab guide

| Lab | Files | What to investigate |
| --- | --- | --- |
| Selective lookup + covering index | sql/01–02 | Sequential scan vs index paths, sorts, heap fetches |
| Predicate and index design | sql/03 | Sargability, partial and expression indexes, GIN and BRIN |
| Read-only diagnostics | sql/04–05 | Waits, locks, relation size, deadlocks, pg_stat_statements |
| Maintenance | sql/06 | Dead tuples, vacuum, analyze, stats lag |
| Blocking/deadlocks | labs/locking.md | Lock graph, timeouts, rollback and consistent lock order |
| Partition pruning | sql/07 | Date ranges, plan pruning, composite PK constraints |
| Benchmarking | bench/ | pgbench read-heavy workload and repeatable test protocol |
| Python health check | scripts/health_check.py | Read-only aggregate metrics, configurable thresholds |
| Incident handling | docs/incident-runbook.md | Triage, mitigation, RCA and prevention |
| Pooling / Aurora | docs/pooling-and-aurora.md | PgBouncer, JDBC/HikariCP, RDS Proxy, cloud metrics |

### Read-only health snapshot and query statistics

After installing psycopg via your approved package workflow, run `python scripts/health_check.py` using the same secure libpq connection configuration. Example thresholds are configurable with `--connection-warn-pct` and `--idle-warn-count`; these are warnings, not production SLOs. Use an authorized monitoring role (e.g. appropriate pg_read_all_stats access where approved) to see other sessions.

For the Compose lab, pg_stat_statements is already preloaded; enable it in the disposable database using `CREATE EXTENSION IF NOT EXISTS pg_stat_statements;` with an authorized user, then run `sql/05_pg_stat_statements.sql`. On a managed service follow its approved extension and parameter-group process.

## Measurement integrity

- Collect actual before/after plans, timings and buffer statistics in a local ignored results directory. Reuse the same data and workload and document warm/cold-cache conditions.
- Core SQL is written for PostgreSQL 17. Ten Python unit tests passed locally on synthetic fixtures; SQL integration was not run locally. The Docker and AWS database runtime are not automatically deployed by GitHub Actions.
- CI includes offline Python checks plus a disposable PostgreSQL service integration job. Real cloud benchmarks and production incident results are not claimed.
- This repo does not include any employer's schema or data. Do not publish plans, logs or snapshots containing real customer or application information.

## Clean up

Close ongoing lab sessions and roll back transactions. For the local Compose database, `docker compose down` stops/removes the container but retains its volume. Use `docker compose down -v` only when you explicitly want to delete all disposable lab data. Do not run destructive cleanup on a shared or production database.

## References

- [EXPLAIN](https://www.postgresql.org/docs/17/using-explain.html)
- [Index-only scans](https://www.postgresql.org/docs/17/indexes-index-only-scans.html)
- [Monitoring statistics](https://www.postgresql.org/docs/17/monitoring-stats.html)
- [Routine vacuuming](https://www.postgresql.org/docs/17/routine-vacuuming.html)
- [Partitioning](https://www.postgresql.org/docs/17/ddl-partitioning.html)
- [pg_stat_statements](https://www.postgresql.org/docs/17/pgstatstatements.html)
- [pgbench](https://www.postgresql.org/docs/17/pgbench.html)
- [Aurora RDS Proxy monitoring](https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/rds-proxy-monitoring-dashboard.html)
