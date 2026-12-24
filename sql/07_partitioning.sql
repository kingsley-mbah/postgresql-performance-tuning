\set ON_ERROR_STOP on
DO $guard$ BEGIN
  IF current_database() <> 'perf_lab' THEN RAISE EXCEPTION 'Wrong database'; END IF;
END; $guard$;
BEGIN;
CREATE TABLE perf_lab.events (
    event_id bigint NOT NULL,
    event_date date NOT NULL,
    value numeric NOT NULL,
    PRIMARY KEY(event_date,event_id)
) PARTITION BY RANGE(event_date);
CREATE TABLE perf_lab.events_2025_01 PARTITION OF perf_lab.events
FOR VALUES FROM ('2025-01-01') TO ('2025-02-01');
CREATE TABLE perf_lab.events_2025_02 PARTITION OF perf_lab.events
FOR VALUES FROM ('2025-02-01') TO ('2025-03-01');
CREATE TABLE perf_lab.events_2025_03 PARTITION OF perf_lab.events
FOR VALUES FROM ('2025-03-01') TO ('2025-04-01');
INSERT INTO perf_lab.events
SELECT n, date '2025-01-01'+((n-1)%90), (n%100)::numeric
FROM generate_series(1,90000) n;
COMMIT;
ANALYZE perf_lab.events;
EXPLAIN (ANALYZE, BUFFERS)
SELECT sum(value) FROM perf_lab.events
WHERE event_date>=date '2025-02-01' AND event_date<date '2025-03-01';
-- Look for only February partition in the plan. Partitioning is not a replacement
-- for appropriate indexes or lifecycle management.
