"""Compare two JSON EXPLAIN ANALYZE plans without claiming causal improvement."""
import argparse
import json
import math
from pathlib import Path


def summarize(document):
    if not isinstance(document, list) or len(document) != 1 or not isinstance(document[0], dict):
        raise ValueError("Expected one PostgreSQL JSON EXPLAIN result")
    item = document[0]
    root = item.get("Plan")
    elapsed = item.get("Execution Time")
    if not isinstance(root, dict) or not isinstance(elapsed, (float, int)) or isinstance(elapsed, bool):
        raise ValueError("Expected an EXPLAIN ANALYZE JSON plan with execution time")
    if not math.isfinite(elapsed) or elapsed < 0:
        raise ValueError("Invalid execution time")
    nodes = []

    def visit(node):
        if not isinstance(node, dict) or not isinstance(node.get("Node Type"), str):
            raise ValueError("Invalid plan node")
        nodes.append(node["Node Type"])
        for child in node.get("Plans", []):
            visit(child)

    visit(root)
    # The root counters already include descendant work. Never sum every node.
    return {
        "execution_ms": elapsed,
        "planning_ms": item.get("Planning Time"),
        "shared_hit_blocks": root.get("Shared Hit Blocks", 0),
        "shared_read_blocks": root.get("Shared Read Blocks", 0),
        "temp_read_blocks": root.get("Temp Read Blocks", 0),
        "temp_written_blocks": root.get("Temp Written Blocks", 0),
        "root_estimated_rows": root.get("Plan Rows"),
        "root_actual_rows": root.get("Actual Rows"),
        "node_types": nodes,
    }


def compare(before, after):
    baseline, changed = summarize(before), summarize(after)
    old, new = baseline["execution_ms"], changed["execution_ms"]
    return {
        "before": baseline, "after": changed,
        "elapsed_reduction_percent": (old - new) / old * 100 if old else None,
        "elapsed_ratio_before_over_after": old / new if new else None,
        "note": "Single-execution observation; repeat with equivalent workload and cache state.",
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    args = parser.parse_args()
    try:
        report = compare(json.loads(args.before.read_text()), json.loads(args.after.read_text()))
    except (OSError, ValueError, TypeError, KeyError) as exc:
        parser.error(f"Cannot compare plan files ({type(exc).__name__})")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
