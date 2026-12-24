\set ON_ERROR_STOP on
DO $guard$ BEGIN
  IF current_database() <> 'perf_lab' THEN RAISE EXCEPTION 'Wrong database'; END IF;
END; $guard$;
-- Regular CREATE INDEX for a disposable lab; production builds need lock,
-- disk and write impact review (consider CONCURRENTLY where supported).
CREATE INDEX orders_customer_created_idx
ON perf_lab.orders(customer_id, created_at DESC)
INCLUDE (order_id, amount, status);
ANALYZE perf_lab.orders;
