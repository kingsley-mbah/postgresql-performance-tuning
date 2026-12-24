import unittest
from scripts.compare_plans import compare, summarize
from scripts.health_check import assess


def plan(ms, node="Seq Scan", read=100):
    return [{"Plan": {"Node Type": node, "Shared Read Blocks": read,
                      "Shared Hit Blocks": 5, "Plan Rows": 20, "Actual Rows": 20,
                      "Plans": [{"Node Type": "Result", "Shared Read Blocks": 99}]},
             "Execution Time": ms, "Planning Time": 0.1}]


class PlanTests(unittest.TestCase):
    def test_compare(self):
        result = compare(plan(20), plan(5, "Index Scan", 2))
        self.assertEqual(result["elapsed_reduction_percent"], 75)
        self.assertEqual(result["elapsed_ratio_before_over_after"], 4)
        self.assertEqual(result["after"]["shared_read_blocks"], 2)

    def test_root_metrics_not_double_counted(self):
        self.assertEqual(summarize(plan(2))["shared_read_blocks"], 100)

    def test_zero_time(self):
        result = compare(plan(0), plan(0))
        self.assertIsNone(result["elapsed_reduction_percent"])
        self.assertIsNone(result["elapsed_ratio_before_over_after"])

    def test_regression(self):
        self.assertEqual(compare(plan(10), plan(20))["elapsed_reduction_percent"], -100)

    def test_reject_non_analyze_plan(self):
        with self.assertRaises(ValueError):
            summarize([{"Plan": {"Node Type": "Seq Scan"}}])

    def test_reject_nan(self):
        with self.assertRaises(ValueError):
            summarize(plan(float("nan")))


class HealthTests(unittest.TestCase):
    def test_healthy(self):
        result = assess(dict(max_connections=100, client_backends=20,
                             idle_in_transaction=0, lock_waiters=0))
        self.assertEqual(result["warnings"], [])

    def test_pressure(self):
        result = assess(dict(max_connections=100, client_backends=82,
                             idle_in_transaction=5, lock_waiters=2))
        self.assertEqual(len(result["warnings"]), 3)
        self.assertEqual(result["client_backends_pct_of_max"], 82)

    def test_invalid_capacity(self):
        with self.assertRaises(ValueError):
            assess(dict(max_connections=0, client_backends=0,
                        idle_in_transaction=0, lock_waiters=0))

    def test_invalid_threshold(self):
        with self.assertRaises(ValueError):
            assess(dict(max_connections=100, client_backends=0,
                        idle_in_transaction=0, lock_waiters=0), 101)


if __name__ == "__main__":
    unittest.main()
