#!/usr/bin/env sh
# Run a SOM_warmup experiment with any SOM implementation that accepts:
#   <vm> [-H N] -cp <classpath> <file.som> [program args...]
# (-H is optional and only used by CSOM; omit --heap when using Java/PySOM/etc.)
#
# Experiment/ and ExperimentStable/ are ordered immediately after Smalltalk/ on the
# classpath so Experiment/BenchmarkHarness.som wins over Examples/Benchmarks.
#
# Usage:
#   ./scripts/run-som-experiment.sh [options] <path/to/file.som> [args to main...]
#
# Options:
#   --vm PATH         SOM executable (default: env SOM_VM)
#   --som-home PATH   SOM-st/SOM tree: must contain Smalltalk/ and Examples/Benchmarks/
#                     (default: env SOM_HOME, else $WARMUP/SOM if that directory exists)
#   -H N, --heap N    Pass -HN to the VM before -cp (CSOM heap size in MB only)
#
# Environment (optional):
#   WARMUP     Repository root (default: parent of scripts/)
#   SOM_VM     Path to the SOM binary or launcher script (required if not --vm)
#   SOM_HOME   Same as --som-home
#
# Examples:
#   SOM_VM=~/som-java/som.sh SOM_HOME=~/SOM-st/SOM \
#     ./scripts/run-som-experiment.sh Experiment/Experiment1.som
#
#   ./scripts/run-som-experiment.sh --vm ~/PySOM/som.sh --som-home ~/SOM-st/SOM \
#     Experiment/Experiment1.som
#
# CSOM (convenience): ./scripts/run-csom-experiment.sh Experiment/Experiment1.som

set -e

WARMUP=${WARMUP:-$(cd "$(dirname "$0")/.." && pwd)}
SOM_VM=${SOM_VM:-}
SOM_HOME=${SOM_HOME:-}
HEAP_MB=""

usage() {
  echo "usage: $0 [--vm PATH] [--som-home PATH] [-H N|--heap N] <file.som> [args...]" >&2
  echo "  Requires SOM_VM or --vm, and SOM_HOME or --som-home or \$WARMUP/SOM." >&2
  exit 2
}

while [ $# -gt 0 ]; do
  case "$1" in
    --vm)
      [ $# -ge 2 ] || usage
      SOM_VM=$2
      shift 2
      ;;
    --som-home)
      [ $# -ge 2 ] || usage
      SOM_HOME=$2
      shift 2
      ;;
    -H|--heap)
      [ $# -ge 2 ] || usage
      HEAP_MB=$2
      shift 2
      ;;
    -h|--help)
      usage
      ;;
    *)
      break
      ;;
  esac
done

[ $# -ge 1 ] || usage
SOM_FILE=$1
shift

if [ -z "$SOM_VM" ]; then
  echo "$0: set SOM_VM or pass --vm PATH to your SOM executable" >&2
  exit 1
fi

if [ ! -x "$SOM_VM" ] && [ ! -f "$SOM_VM" ]; then
  echo "$0: SOM VM not found or not executable: $SOM_VM" >&2
  exit 1
fi

if [ -z "$SOM_HOME" ]; then
  if [ -d "$WARMUP/SOM/Smalltalk" ]; then
    SOM_HOME=$WARMUP/SOM
  fi
fi

if [ -z "$SOM_HOME" ] || [ ! -d "$SOM_HOME/Smalltalk" ]; then
  echo "$0: need a SOM standard library tree with Smalltalk/ and Examples/Benchmarks/." >&2
  echo "  Pass --som-home PATH or set SOM_HOME (e.g. a clone of https://github.com/SOM-st/SOM)." >&2
  exit 1
fi

CP_RAW=$("$WARMUP/scripts/som-experiment-classpath.sh" "$SOM_HOME" "$WARMUP")

CP=$(printf '%s' "$CP_RAW" | python3 -c '
import os, sys
parts = sys.stdin.read().strip().split(":")
exp_i = es_i = None
for i, p in enumerate(parts):
    base = os.path.basename(p.rstrip(os.sep))
    if base == "ExperimentStable":
        es_i = i
    elif base == "Experiment":
        exp_i = i
if exp_i is None or es_i is None:
    sys.stderr.write("classpath missing Experiment or ExperimentStable paths\n")
    sys.exit(1)
smalltalk = parts[0]
rest = [p for j, p in enumerate(parts[1:]) if j + 1 not in (exp_i, es_i)]
out = [smalltalk, parts[exp_i], parts[es_i]] + rest
print(":".join(out))
')

if [ -n "$HEAP_MB" ]; then
  exec "$SOM_VM" -H"$HEAP_MB" -cp "$CP" "$SOM_FILE" "$@"
else
  exec "$SOM_VM" -cp "$CP" "$SOM_FILE" "$@"
fi
