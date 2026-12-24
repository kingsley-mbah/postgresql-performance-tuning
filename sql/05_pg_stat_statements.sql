\set ON_ERROR_STOP on
-- Requires preloaded extension and appropriate privileges.
-- CREATE EXTENSION is a setup change; execute separately in a lab only.
-- CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
SELECT queryid, calls, round(total_exec_time::numeric,2) AS total_ms,
       round(mean_exec_time::numeric,2) AS mean_ms,
       rows, shared_blks_hit, shared_blks_read, temp_blks_written
FROM pg_stat_statements
WHERE dbid=(SELECT oid FROM pg_database WHERE datname=current_database())
ORDER BY total_exec_time DESC LIMIT 20;
-- These counters are cumulative since reset; take two interval snapshots.
-- Raw SQL can expose sensitive text. Retrieve only with authorized access.
-- SELECT queryid, query FROM pg_stat_statements WHERE queryid = <reviewed_queryid>;
