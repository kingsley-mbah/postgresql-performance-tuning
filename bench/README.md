# Benchmark protocol

Use the same dataset, client, query, concurrency and test duration before and after a change. Record hardware, engine version, parameter settings, table sizes, index size, cache state and competing workload.

After setup but before sql/02_add_index.sql, run:
```bash
pgbench -n -f bench/orders-read.sql -c 4 -j 2 -T 30 -P 10 perf_lab
```
Repeat three times under equivalent conditions; preserve the output locally. Apply sql/02_add_index.sql and repeat with identical parameters. On a local Compose instance use the correct PGHOST/PGPORT/PGUSER environment. Use secure libpq authentication.

Compare successful TPS, mean latency, failures and per-interval variability. If collecting transaction logs for percentiles, keep them private and calculate p95/p99 from the same workload protocol. Raise client counts gradually in a disposable environment and stop if resource limits are approached. This workload is read-only and not equivalent to a mixed OLTP production benchmark. Evaluate write-heavy traffic and index maintenance costs separately.

Do not flush shared/OS caches or run destructive load tests in production. The plan comparison tool reports per-execution metrics, not a percentile or guaranteed speedup. Repeat under comparable cache conditions.
