#!/usr/bin/env sh
# Run a SOM_warmup experiment entry with CSOM and a correct classpath.
#
# Experiment/ must appear before Examples/Benchmarks so Experiment/BenchmarkHarness.som
# is used. Default heap is 128 MB (CSOM's default 1 MB is too small).
#
# Usage:
#   ./scripts/run-csom-experiment.sh [options] <path/to/file.som> [args to main...]
#
# Options:
#   -H N, --heap N   Heap size in MB (default: 128 or HEAP_MB)
#
# Environment (optional):
#   WARMUP    Repository root (default: parent of scripts/)
#   CSOM      Path to CSOM binary (default: $WARMUP/CSOM/CSOM)
#   SOM_LIB   Must be CSOM's core-lib (Smalltalk/ contains SOMCore.csp from "make"). Do not use a
#             plain SOM-st/SOM Java checkout — CSOM will fail to dlopen primitives. Default: $WARMUP/CSOM/core-lib
#
# Example:
#   ./scripts/run-csom-experiment.sh Experiment/Experiment1.som
#
# Troubleshooting:
#   - "Lexer failed to read file... buffer space": stock CSOM uses an 8K line buffer; Json.som
#     has a ~26K-char line. This repo's CSOM patch raises that (heap-allocated buffers). After
#     pulling, rebuild with: (cd CSOM && make clean && make)
#   - "Unable to resolve CD": som-experiment-classpath.sh adds CD from core-lib or ./SOM/Examples/AreWeFastYet/CD.
#   - "dlopen ... SOMCore.csp": SOM_LIB must be CSOM/core-lib (run "make" in CSOM). Do not set SOM_LIB to ./SOM.

set -e

WARMUP=${WARMUP:-$(cd "$(dirname "$0")/.." && pwd)}
CSOM_BIN=${CSOM:-$WARMUP/CSOM/CSOM}
# CSOM requires core-lib/Smalltalk (SOMCore.csp + Object.csp from "make"). CD can come from ./SOM via som-experiment-classpath.sh.
SOM_LIB=${SOM_LIB:-$WARMUP/CSOM/core-lib}
HEAP_MB=${HEAP_MB:-128}

usage() {
  echo "usage: $0 [-H N|--heap N] <file.som> [args...]" >&2
  exit 2
}

while [ $# -gt 0 ]; do
  case "$1" in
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

if [ ! -x "$CSOM_BIN" ] && [ ! -f "$CSOM_BIN" ]; then
  echo "$0: CSOM binary not found: $CSOM_BIN" >&2
  echo "  Build: (cd $WARMUP/CSOM && make)" >&2
  exit 1
fi

if [ ! -d "$SOM_LIB/Smalltalk" ]; then
  echo "$0: SOM_LIB missing Smalltalk/: $SOM_LIB" >&2
  echo "  Try: (cd $WARMUP/CSOM && git submodule update --init --recursive)" >&2
  exit 1
fi

if [ ! -f "$SOM_LIB/Smalltalk/SOMCore.csp" ]; then
  echo "$0: CSOM primitives missing: $SOM_LIB/Smalltalk/SOMCore.csp" >&2
  echo "  Build CSOM: (cd $WARMUP/CSOM && make)" >&2
  echo "  Use SOM_LIB=$WARMUP/CSOM/core-lib (not a standalone SOM-st/SOM tree)." >&2
  exit 1
fi

CP_RAW=$("$WARMUP/scripts/som-experiment-classpath.sh" "$SOM_LIB" "$WARMUP")

# Put Experiment/ and ExperimentStable/ immediately after Smalltalk/ so the
# harness from this repo wins over Examples/Benchmarks/BenchmarkHarness.som.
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

exec "$CSOM_BIN" -H"$HEAP_MB" -cp "$CP" "$SOM_FILE" "$@"
