\set ON_ERROR_STOP on
DO $guard$ BEGIN
  IF current_database() <> 'perf_lab' THEN RAISE EXCEPTION 'Wrong database'; END IF;
END; $guard$;

-- Function on indexed column vs range predicate.
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM perf_lab.orders
WHERE customer_id=42 AND date(created_at)=date '2025-04-01';
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM perf_lab.orders
WHERE customer_id=42 AND created_at>=timestamp '2025-04-01'
                     AND created_at<timestamp '2025-04-02';

-- Partial index: the query predicate must imply the index predicate.
CREATE INDEX orders_open_created_idx ON perf_lab.orders(created_at)
WHERE status='OPEN';
EXPLAIN (ANALYZE, BUFFERS)
SELECT order_id FROM perf_lab.orders WHERE status='OPEN'
  AND created_at>=timestamp '2025-12-01' ORDER BY created_at LIMIT 20;

-- Expression index: match the indexed expression.
CREATE INDEX customers_lower_name_idx ON perf_lab.customers(lower(name));
EXPLAIN (ANALYZE, BUFFERS)
SELECT customer_id FROM perf_lab.customers WHERE lower(name)='customer 42';

-- GIN: JSONB containment; choose opclass based on operators and workload.
CREATE INDEX orders_metadata_gin_idx ON perf_lab.orders USING gin(metadata);
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM perf_lab.orders WHERE metadata @> '{"priority":"high"}';

-- BRIN: compact index on correlated physical ranges. Our synthetic timestamps
-- are cyclic, so poor correlation is expected; a sequential scan may win.
CREATE INDEX orders_created_brin_idx ON perf_lab.orders USING brin(created_at);
ANALYZE perf_lab.orders;
SELECT attname, correlation FROM pg_stats
WHERE schemaname='perf_lab' AND tablename='orders' AND attname='created_at';
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*) FROM perf_lab.orders
WHERE created_at>=timestamp '2025-12-30'
  AND created_at<timestamp '2026-01-01';

SELECT indexrelname, pg_size_pretty(pg_relation_size(indexrelid)) AS index_size,
       idx_scan, idx_tup_read, idx_tup_fetch
FROM pg_stat_user_indexes WHERE schemaname='perf_lab' ORDER BY indexrelname;
-- Compare plans and write overhead. Don't keep every index just because it exists.
