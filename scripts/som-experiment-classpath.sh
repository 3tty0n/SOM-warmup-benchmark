#!/usr/bin/env sh
# Print a SOM -cp classpath string for the experiment benchmarks.
#
# Usage:
#   som-experiment-classpath.sh SOM_REPO_ROOT [WARMUP_REPO_ROOT]
#
# SOM_REPO_ROOT  — SOM-st/SOM tree with Smalltalk/ and Examples/Benchmarks/. For CSOM, this must be
#   CSOM/core-lib (not a standalone SOM/ Java repo): CSOM builds SOMCore.csp into core-lib/Smalltalk.
# WARMUP_REPO_ROOT — root of this repository (contains Experiment/, ExperimentStable/). Defaults to
#   the parent directory of this script.
#
# Example:
#   export SOM=~/src/SOM WARMUP=~/src/SOM_warmup
#   ./som.sh -cp "$(som-experiment-classpath.sh "$SOM" "$WARMUP")" \
#     "$WARMUP/Experiment/Experiment1.som"

set -e
SOM_ROOT=${1:?"usage: $0 SOM_REPO_ROOT [WARMUP_REPO_ROOT]"}
WARMUP_ROOT=${2:-$(cd "$(dirname "$0")/.." && pwd)}

case "$SOM_ROOT" in
  */) ;;
  *) SOM_ROOT="$SOM_ROOT/" ;;
esac
case "$WARMUP_ROOT" in
  */) ;;
  *) WARMUP_ROOT="$WARMUP_ROOT/" ;;
esac

B="$SOM_ROOT"Examples/Benchmarks
# CD benchmark: SOM-st/SOM uses Examples/AreWeFastYet/CD (not Examples/Benchmarks/CD).
CD_AWFY="${SOM_ROOT}Examples/AreWeFastYet/CD"
CD_BENCH="${B}/CD"
CD_FALLBACK="${WARMUP_ROOT}SOM/Examples/AreWeFastYet/CD"
if [ -d "$CD_AWFY" ]; then
  CD_DIR=$CD_AWFY
elif [ -d "$CD_BENCH" ]; then
  CD_DIR=$CD_BENCH
elif [ -d "$CD_FALLBACK" ]; then
  CD_DIR=$CD_FALLBACK
else
  echo "$0: error: CD benchmark directory not found. Expected one of:" >&2
  echo "  $CD_AWFY" >&2
  echo "  $CD_BENCH" >&2
  echo "  $CD_FALLBACK  (companion clone under the warmup repo)" >&2
  echo "Use: git submodule update --remote in CSOM/core-lib, or clone SOM-st/SOM as ./SOM." >&2
  exit 1
fi

printf '%s' \
  "${SOM_ROOT}Smalltalk:${B}:${B}/NBody:${B}/Json:${B}/DeltaBlue:${CD_DIR}:${WARMUP_ROOT}Experiment:${WARMUP_ROOT}ExperimentStable"
