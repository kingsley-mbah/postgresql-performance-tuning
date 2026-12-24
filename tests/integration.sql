\set ON_ERROR_STOP on
DO $test$
BEGIN
  IF (SELECT count(*) FROM perf_lab.orders) <> 10000 THEN
    RAISE EXCEPTION 'Unexpected CI synthetic row count';
  END IF;
  IF to_regclass('perf_lab.orders_customer_created_idx') IS NULL THEN
    RAISE EXCEPTION 'Missing expected index';
  END IF;
  IF (SELECT count(*) FROM perf_lab.events) <> 90000 THEN
    RAISE EXCEPTION 'Unexpected partitioned row count';
  END IF;
  IF (SELECT count(*) FROM perf_lab.churn_test) <> 18000 THEN
    RAISE EXCEPTION 'Unexpected maintenance lab row count';
  END IF;
END;
$test$;
