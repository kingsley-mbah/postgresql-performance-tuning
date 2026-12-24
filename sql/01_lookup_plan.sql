-- Read-only. The same query and parameters before and after adding the index.
EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
SELECT order_id, created_at, amount, status
FROM perf_lab.orders
WHERE customer_id=42 AND created_at >= timestamp '2025-07-01'
ORDER BY created_at DESC
LIMIT 20;
