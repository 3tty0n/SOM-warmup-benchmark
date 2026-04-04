#!/usr/bin/env sh
# Print a SOM -cp classpath string for the experiment benchmarks.
#
# Usage:
#   som-experiment-classpath.sh SOM_REPO_ROOT [WARMUP_REPO_ROOT]
#
# SOM_REPO_ROOT  — clone of https://github.com/SOM-st/SOM (contains Smalltalk/, Examples/Benchmarks/)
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
printf '%s' \
  "${SOM_ROOT}Smalltalk:${B}:${B}/NBody:${B}/Json:${B}/DeltaBlue:${B}/CD:${WARMUP_ROOT}Experiment:${WARMUP_ROOT}ExperimentStable"
