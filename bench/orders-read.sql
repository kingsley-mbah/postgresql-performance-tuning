\set customer random(1, 10000)
SELECT order_id, created_at, amount, status
FROM perf_lab.orders
WHERE customer_id=:customer
  AND created_at>=timestamp '2025-07-01'
ORDER BY created_at DESC LIMIT 20;
