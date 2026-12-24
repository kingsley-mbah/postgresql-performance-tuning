# Connection management and AWS Aurora PostgreSQL

## JDBC/HikariCP, PgBouncer, and RDS Proxy

Start with a measured connection budget: application replicas × pools per process × max pool size, plus maintenance, administration, monitoring, replication and reserve. A 20-replica deployment each allowing 25 physical connections can demand 500 backend sessions before other users. Adjust to measured concurrency and CPU/IO, not just the advertised max_connections.

- Java/HikariCP: inspect active, idle, pending, acquisition timeouts and leak indicators. Ensure connections and transactions are closed on every path. Set timeouts and pool limits based on real latency and server capacity; avoid unlimited queues.
- PgBouncer: session pool keeps a backend for the client session; transaction pooling releases it at transaction end, so test session-scoped state, temporary tables, advisory locks and prepared statements. Use TLS and secure authentication; deploy in an approved private environment. Inspect SHOW POOLS, SHOW STATS and server connections through authorized PgBouncer administration.
- RDS Proxy: managed alternative for supported AWS targets, credentials, pooling and failover integration. Session pinning reduces multiplexing; check application session state, proxy metrics and client-to-backend connection ratios. It is not a query optimizer. Validate driver behavior, timeouts, authentication, failover and transaction retry semantics.
- Read replicas can serve eligible read-only traffic, subject to replica lag/read-after-write requirements; they do not solve writer-side poor plans or lock contention.

## AWS incident triage

Correlate Aurora CPUUtilization, DatabaseConnections, FreeableMemory, read/write latency, workload waits, replica lag, and CloudWatch/Database Insights metrics with sampled pg_stat_activity and query statistics. Use the supported dashboard/insight mode for your engine and region. Check recent deployment and failover events. Parameter changes must be reviewed for scope (cluster vs instance), restart impact and compatibility.

For RDS Proxy review DatabaseConnections, ClientConnections, borrow latency, and DatabaseConnectionsCurrentlySessionPinned. Keep connection metrics in context of overall workload and max capacity. Don't make a large pool change under incident pressure without rollback and monitoring.

Reference: [RDS Proxy workload considerations](https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/rds-proxy-best-practices.workload-considerations.html) and [monitoring dashboard](https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/rds-proxy-monitoring-dashboard.html).
