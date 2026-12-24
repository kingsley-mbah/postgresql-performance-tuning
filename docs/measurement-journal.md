# Measurement journal

Use actual locally collected results only. Store raw plans and logs in the ignored results/ folder.

| Experiment | Baseline | Changed | Result |
| --- | --- | --- | --- |
| Million-row lookup | pending | pending | not measured |
| Covering/partial index | pending | pending | not measured |
| GIN/BRIN | pending | pending | not measured |
| pgbench repeated workload | pending | pending | not measured |
| Vacuum / analyze | pending | pending | not measured |
| Blocking / deadlock | pending | pending | not measured |
| Partition pruning | pending | pending | not measured |
| Python health check against DB | pending | pending | not measured |
| Aurora / RDS Proxy | pending | pending | not provisioned |

Record date, engine version, row count, hardware, cache state, test commands, concurrency, query fingerprint, plan node types, estimated/actual rows, shared read/hit blocks, latency and write impact. Distinguish elapsed time from throughput and application latency. Summarize root cause, change, rollback and lessons learned.

Initial publication: 10 Python unit tests passed locally using synthetic plan/health fixtures; Python code compiled and both YAML files parsed. PostgreSQL client/server and Docker were unavailable in the local validation environment, so SQL integration and runtime benchmark results are not yet verified.
