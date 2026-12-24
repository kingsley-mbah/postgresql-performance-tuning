\set ON_ERROR_STOP on
DO $guard$ BEGIN
  IF current_database() <> 'perf_lab' THEN RAISE EXCEPTION 'Wrong database'; END IF;
END; $guard$;
-- Separate small table to avoid changing the benchmark workload.
CREATE TABLE perf_lab.churn_test AS
SELECT n AS id, repeat('x',200) AS payload FROM generate_series(1,20000) n;
ALTER TABLE perf_lab.churn_test ADD PRIMARY KEY(id);
ANALYZE perf_lab.churn_test;
UPDATE perf_lab.churn_test SET payload=repeat('y',200) WHERE id<=15000;
DELETE FROM perf_lab.churn_test WHERE id>18000;
SELECT pg_stat_clear_snapshot();
SELECT relname, n_live_tup, n_dead_tup, last_vacuum, last_autovacuum,
       pg_size_pretty(pg_total_relation_size(relid)) AS total_size
FROM pg_stat_user_tables WHERE schemaname='perf_lab' AND relname='churn_test';

-- Must run outside a transaction. Normal vacuum makes space reusable;
-- it does not normally shrink the on-disk file.
VACUUM (ANALYZE) perf_lab.churn_test;
SELECT pg_stat_clear_snapshot();
SELECT relname,n_live_tup,n_dead_tup,last_vacuum,last_analyze,
       pg_size_pretty(pg_total_relation_size(relid)) AS total_size
FROM pg_stat_user_tables WHERE schemaname='perf_lab' AND relname='churn_test';
-- Statistics are estimates and may lag. Autovacuum can also run during the lab.
