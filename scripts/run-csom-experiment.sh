#!/usr/bin/env sh
# Run a SOM_warmup experiment entry with CSOM and a correct classpath.
# This is a thin wrapper around scripts/run-som-experiment.sh with CSOM-specific defaults
# and checks (core-lib, SOMCore.csp, default heap).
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
#   SOM_LIB   CSOM's core-lib (Smalltalk/ contains SOMCore.csp from "make"). Default: $WARMUP/CSOM/core-lib
#
# For other SOM implementations (Java SOM, PySOM, TruffleSOM, etc.), use:
#   ./scripts/run-som-experiment.sh --vm ... --som-home ...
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

exec "$WARMUP/scripts/run-som-experiment.sh" --vm "$CSOM_BIN" --som-home "$SOM_LIB" --heap "$HEAP_MB" "$SOM_FILE" "$@"
