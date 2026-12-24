# Blocking and deadlock rehearsal

Run only in the disposable perf_lab database. Use three psql sessions and choose explicit session application names. Every transaction must end with COMMIT or ROLLBACK (these tests use ROLLBACK). Create no blocked workload on production.

## Blocking

Session A:
```sql
SET application_name='lab-blocker';
SET idle_in_transaction_session_timeout='2min';
BEGIN;
UPDATE perf_lab.orders SET amount=amount+1 WHERE order_id=1;
-- Leave transaction uncommitted long enough to observe; do not walk away.
```
Session B:
```sql
SET application_name='lab-waiter';
SET lock_timeout='30s';
BEGIN;
UPDATE perf_lab.orders SET amount=amount+2 WHERE order_id=1;
```
While B is waiting, session C:
```sql
SELECT a.pid AS waiting_pid, a.wait_event_type, a.wait_event,
       b.pid AS blocker_pid, b.state AS blocker_state,
       now()-b.xact_start AS blocker_transaction_age
FROM pg_stat_activity a
CROSS JOIN LATERAL unnest(pg_blocking_pids(a.pid)) AS blocker(pid)
JOIN pg_stat_activity b ON b.pid=blocker.pid
WHERE a.datname=current_database();
```
Roll back A. B should proceed or time out; roll back B regardless. Confirm both sessions are clear. Session B may require rollback after a lock timeout. Don't terminate sessions just because they are old; production impact and transaction rollback matter.

## Deadlock

Use two lab sessions. Run the steps in order, not all at once:

| Session A | Session B |
| --- | --- |
| BEGIN; UPDATE perf_lab.orders SET amount=amount+1 WHERE order_id=1; | |
| | BEGIN; UPDATE perf_lab.orders SET amount=amount+1 WHERE order_id=2; |
| UPDATE perf_lab.orders SET amount=amount+1 WHERE order_id=2; (waits) | |
| | UPDATE perf_lab.orders SET amount=amount+1 WHERE order_id=1; (cycle) |
| ROLLBACK; | ROLLBACK; |

Ensure the previous blocking lab is fully rolled back and session timeouts allow deadlock detection. PostgreSQL should detect the cycle and abort one transaction (SQLSTATE 40P01). The surviving session may proceed. Roll back both, then check the cumulative deadlock counter in pg_stat_database; the metric can lag.

In application code, acquire locks in a consistent order, keep transactions short, and implement bounded, whole-transaction retries with backoff for retryable failures. Verify idempotency and business semantics; do not retry arbitrary failed statements inside an aborted transaction.
