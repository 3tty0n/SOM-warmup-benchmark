#!/usr/bin/env python3
"""Extract experiment workload metadata from .som sources into spec/experiments.json."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SPEC = ROOT / "spec" / "experiments.json"

# benchmarkClass: Name ... numIterations: N ... innerIterations: M
BLOCK_RE = re.compile(
    r"benchmarkClass:\s*(\w+)\s*\.\s*"
    r"self\s+numIterations:\s*(\d+)\s*\.\s*"
    r"self\s+innerIterations:\s*(\d+)\s*\.\s*"
    r"self\s+runBenchmark",
    re.MULTILINE | re.DOTALL,
)


def parse_exec(path: Path) -> list[dict]:
    text = path.read_text(encoding="utf-8")
    out: list[dict] = []
    for m in BLOCK_RE.finditer(text):
        out.append(
            {
                "benchmark": m.group(1),
                "numIterations": int(m.group(2)),
                "innerIterations": int(m.group(3)),
            }
        )
    return out


def main() -> int:
    experiments: dict[str, dict] = {}
    canonical: list[dict] | None = None

    exp_dir = ROOT / "Experiment"
    for f in sorted(exp_dir.glob("Experiment*.som")):
        if f.name == "BenchmarkHarness.som":
            continue
        steps = parse_exec(f)
        if not steps:
            print(f"warning: no steps parsed from {f}", file=sys.stderr)
        name = f.stem
        experiments[name] = {"kind": "shuffle", "steps": steps}
        if name == "Experiment1":
            canonical = steps

    stable_dir = ROOT / "ExperimentStable"
    for f in sorted(stable_dir.glob("ExperimentStable*.som")):
        if f.name == "ExperimentStable.som":
            continue
        steps = parse_exec(f)
        if not steps:
            print(f"warning: no steps parsed from {f}", file=sys.stderr)
        experiments[f.stem] = {"kind": "stable", "steps": steps}

    if canonical is None:
        print("error: Experiment1.som not found or empty", file=sys.stderr)
        return 1

    doc = {
        "description": (
            "SOM experiment benchmarks: each suite runs 16 standard SOM benchmarks "
            "with fixed (numIterations, innerIterations) per benchmark name; shuffle "
            "variants differ only in execution order. Stable variants repeat the full "
            "suite per outer iteration with wall-clock timing."
        ),
        "reference_benchmark_order": [s["benchmark"] for s in canonical],
        "canonical_tuples": {
            s["benchmark"]: {
                "numIterations": s["numIterations"],
                "innerIterations": s["innerIterations"],
            }
            for s in canonical
        },
        "experiments": experiments,
    }

    SPEC.parent.mkdir(parents=True, exist_ok=True)
    SPEC.write_text(json.dumps(doc, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {SPEC}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
