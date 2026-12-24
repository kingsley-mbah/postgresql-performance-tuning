-- Read-only. Default output excludes raw query text and client addresses.
SELECT now() AS sampled_at, current_database(), current_setting('server_version');
SELECT state, wait_event_type, wait_event, count(*) AS sessions
FROM pg_stat_activity WHERE datname=current_database() AND backend_type='client backend'
GROUP BY state, wait_event_type, wait_event ORDER BY sessions DESC;
SELECT pid, state, wait_event_type, wait_event,
       now()-xact_start AS transaction_age,
       pg_blocking_pids(pid) AS blocking_pids
FROM pg_stat_activity
WHERE datname=current_database() AND pid<>pg_backend_pid()
  AND (cardinality(pg_blocking_pids(pid))>0 OR xact_start IS NOT NULL)
ORDER BY xact_start NULLS LAST;
SELECT locktype, mode, granted, count(*) AS lock_count
FROM pg_locks GROUP BY locktype,mode,granted ORDER BY granted,lock_count DESC;
SELECT schemaname, relname, n_live_tup, n_dead_tup,
       last_autovacuum, last_autoanalyze,
       pg_size_pretty(pg_total_relation_size(relid)) AS total_size
FROM pg_stat_user_tables ORDER BY pg_total_relation_size(relid) DESC LIMIT 20;
SELECT datname, xact_commit, xact_rollback, blks_hit, blks_read,
       temp_files, temp_bytes, deadlocks, stats_reset
FROM pg_stat_database WHERE datname=current_database();
SELECT current_setting('max_connections')::integer AS max_connections,
       count(*) FILTER (WHERE backend_type='client backend') AS client_backends
FROM pg_stat_activity;
