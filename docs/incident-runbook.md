# Production incident runbook

## First response

1. Confirm impact and scope: app latency/error rate, affected endpoints and databases, start time, recent deployments, regional or infrastructure events. Establish an incident lead and communications cadence.
2. Preserve evidence. Sample database metrics, connection state, wait events, blockers, CPU/IO/memory, application traces and query statistics. Prefer read-only diagnostics. Do not expose protected query text or credentials.
3. Separate resource exhaustion, blocking, storage/network issues and a bad execution plan. CPU can be low during a severe lock incident. Do not assume a query is slow solely because a sequential scan appears.
4. Choose the least disruptive mitigation under the incident process. Roll back a known bad app release, reduce demand, temporarily limit concurrency, or ask the owner to end an unnecessary transaction. Cancellation/termination can roll back work; assess impact and approvals.
5. Confirm recovery with business-facing SLOs and stable database metrics. Capture timeline, contributing conditions, why alerting did/didn't work, remediation owners and regression tests.

## Diagnostic scenarios

| Symptom | Evidence | Next action |
| --- | --- | --- |
| Query suddenly slower | Change in plan, estimated vs actual rows, buffers, sort spill, recent stats/schema changes | Compare plans under representative data; review stats, SQL shape and indexes |
| Lock waits | pg_blocking_pids, pg_stat_activity, xact_start, pg_locks | Identify root blocker and business purpose; resolve transaction ownership before cancellation |
| Connection errors | Client pool metrics, active/idle backend counts, max_connections, reserved capacity | Check pool multiplication, leaks, timeout/circuit-breaker; avoid blindly increasing max_connections |
| High temp I/O | temp_bytes delta, sort/hash spill, execution plan | Reduce intermediate rows, check index/query, tune per workload; work_mem is per operation and can multiply across sessions |
| Dead tuple growth | n_dead_tup estimate, autovacuum activity, long transactions, replication slots | Check cleanup blockers, worker backlog, table-specific threshold; verify with appropriate bloat measurement |
| Deadlock count rises | SQLSTATE 40P01, logs, consistent lock-order violations | Retry whole transaction safely; fix access order |
| Reporting impacts OLTP | CPU/IO, concurrent scans, workload timing | Workload isolation/read replicas where consistent with read semantics; review plans and caching |

## Index change safety

For production index builds, estimate disk/IO, write amplification and lock risk. CREATE INDEX CONCURRENTLY may reduce write blocking but performs extra work, cannot run inside a transaction block, and failed operations can leave invalid indexes. Review pg_index.indisvalid/indisready and rollback plans. Do not drop an index before checking constraints, query dependencies, and the observation window since stats reset.

## Autovacuum

VACUUM normally marks space reusable, ANALYZE refreshes planner statistics. VACUUM FREEZE addresses tuple age when appropriate; monitor xid age and freeze operations. VACUUM FULL rewrites a table and takes an exclusive lock; do not use casually. The n_dead_tup estimate is not exact bloat. Check old transactions and slots retaining visibility horizons. Review autovacuum thresholds for large tables: base threshold plus scale factor times estimated table size (and applicable configuration caps/insert triggers). Tune only after measuring workload and maintenance capacity. Never disable autovacuum as a blanket solution.

## PostgreSQL observability

Enable pg_stat_statements using an approved server/parameter group change (shared_preload_libraries requires restart if changed) and create extension in the relevant database with appropriate privileges. Query identifiers and cumulative counters help prioritize high-total-cost and high-mean queries; reset boundaries and interval deltas matter. Avoid exposing raw text. EXPLAIN ANALYZE executes SQL, so run representative read-only statements in a controlled environment; use explicit safeguards before considering DML.
