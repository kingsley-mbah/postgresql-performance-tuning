\set ON_ERROR_STOP on
\if :{?rows}
\else
\set rows 1000000
\endif

-- Guard writes to the disposable database; failure aborts psql.
DO $guard$
BEGIN
  IF current_database() <> 'perf_lab' THEN
    RAISE EXCEPTION 'Only run this lab on perf_lab';
  END IF;
END;
$guard$;
SELECT 1 / CASE WHEN :'rows'::integer BETWEEN 10000 AND 1000000 THEN 1 ELSE 0 END;

BEGIN;
CREATE SCHEMA perf_lab;
CREATE TABLE perf_lab.customers (
    customer_id integer PRIMARY KEY,
    name text NOT NULL
);
INSERT INTO perf_lab.customers
SELECT n, 'Customer ' || n FROM generate_series(1,10000) AS n;

CREATE TABLE perf_lab.orders (
    order_id bigint PRIMARY KEY,
    customer_id integer NOT NULL REFERENCES perf_lab.customers,
    created_at timestamp NOT NULL,
    status text NOT NULL CHECK (status IN ('OPEN','PAID','CANCELLED')),
    amount numeric(12,2) NOT NULL,
    metadata jsonb NOT NULL
);
INSERT INTO perf_lab.orders (order_id, customer_id, created_at, status, amount, metadata)
SELECT n, ((n-1)%10000)+1,
       timestamp '2025-01-01' + (n%365)*interval '1 day' + (n%86400)*interval '1 second',
       CASE (n/10000)%10 WHEN 0 THEN 'OPEN' WHEN 1 THEN 'CANCELLED' ELSE 'PAID' END,
       (n%100000)::numeric/100,
       jsonb_build_object('channel',CASE WHEN n%2=0 THEN 'web' ELSE 'mobile' END,
                          'priority',CASE WHEN n%20=0 THEN 'high' ELSE 'normal' END)
FROM generate_series(1, :'rows'::integer) AS n;
COMMIT;
ANALYZE perf_lab.customers;
ANALYZE perf_lab.orders;
