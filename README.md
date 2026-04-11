# SOM Experiment Benchmarks

Large-scale benchmarks for [SOM (Simple Object Machine)](https://som-st.github.io/) implementations.
Each benchmark runs 16 standard SOM benchmarks in a different shuffled order within a single invocation, designed to evaluate JIT compilation behavior under diverse workloads.

## Structure

```
Experiment/
  BenchmarkHarness.som                   # Subclass for experiments (use this on classpath)
  Experiment1.som ... Experiment20.som   # Shuffled-order, single-pass execution
  ExperimentRandom.som                   # Randomized order variant
ExperimentStable/
  ExperimentStable.som                   # Base stable experiment
  ExperimentStable1.som ... ExperimentStable20.som  # Iterated execution with timing
spec/
  experiments.json                       # Machine-readable workloads (orders + iteration counts)
som-vms/
  README.md                              # Using locally cloned VMs (Java SOM, PySOM, SOM++; sources are gitignored)
scripts/
  som-experiment-classpath.sh              # Prints a correct -cp string for any SOM VM
  run-som-experiment.sh                    # Runs an experiment with any SOM (`-cp`, optional `-H` for CSOM)
  run-csom-experiment.sh                   # Same, with CSOM defaults and core-lib checks
  setup-som-vms.sh                         # Clones and builds extra VMs into som-vms/
tools/
  extract_experiment_spec.py             # Regenerates spec/experiments.json from the .som sources
```

### Experiment (shuffle)

Each `ExperimentN` runs the same 16 benchmarks in a unique shuffled order.
A single invocation executes all benchmarks once and prints the total time in milliseconds.

### ExperimentStable

Each `ExperimentStableN` runs the same shuffled benchmark set repeatedly for a given number of iterations,
measuring per-iteration time with `system clock_monotonic`. This is useful for measuring stabilized (warm) performance.

## Included Benchmarks

NBody, PageRank, Bounce, BubbleSort, Fannkuch, Mandelbrot, Queens, QuickSort,
Storage, DeltaBlue, Json, Permute, CD, Sieve, Towers, TreeSort

## Machine-readable specification

[`spec/experiments.json`](spec/experiments.json) lists every `Experiment*` / `ExperimentStable*` workload: benchmark name, `numIterations`, `innerIterations`, and execution order. Shuffle variants only differ in order; the per-benchmark iteration settings are the same everywhere (see `canonical_tuples`). Use this to reimplement the suite in another language or VM, or to verify a port.

Regenerate after editing `.som` files:

```sh
python3 tools/extract_experiment_spec.py
```

## Classpath helper

Any SOM implementation needs the standard library, all benchmark class directories, and this repo’s `Experiment/` and `ExperimentStable/` (the latter so stable harnesses resolve). The script prints a single colon-separated classpath (no `-cp`):

```sh
export CP="$(./scripts/som-experiment-classpath.sh /path/to/SOM-st/SOM /path/to/SOM_warmup)"
./your-som -cp "$CP" /path/to/SOM_warmup/Experiment/Experiment1.som
```

Put `Experiment/` **before** `Examples/Benchmarks` on the classpath so `Experiment/BenchmarkHarness.som` (timing via `system ticks` in `doRuns:`) is the one loaded, matching the published harness behavior.

### Generic experiment runner (any SOM VM)

[`scripts/run-som-experiment.sh`](scripts/run-som-experiment.sh) builds the classpath (via `som-experiment-classpath.sh`), reorders `Experiment/` ahead of `Examples/Benchmarks`, and runs your VM as:

`SOM_VM [-H N] -cp CLASSPATH file.som [args…]`

Omit `--heap` for VMs that do not use CSOM’s `-H` flag (e.g. Java SOM: set heap inside a wrapper script or JVM options).

```sh
export WARMUP=/path/to/SOM_warmup
export SOM_HOME=/path/to/SOM-st/SOM    # clone with Smalltalk/ + Examples/Benchmarks/
export SOM_VM=/path/to/som.sh          # or pysom, truffle launcher, etc.

"$WARMUP/scripts/run-som-experiment.sh" "$WARMUP/Experiment/Experiment1.som"
```

Equivalent with explicit flags:

```sh
./scripts/run-som-experiment.sh --vm /path/to/som.sh --som-home /path/to/SOM-st/SOM \
  Experiment/Experiment1.som
```

If `SOM_HOME` is unset, the script uses `$WARMUP/SOM` when that directory exists (e.g. after `git clone https://github.com/SOM-st/SOM.git SOM` in the warmup repo).

**CSOM** remains easiest via [`scripts/run-csom-experiment.sh`](scripts/run-csom-experiment.sh), which sets `--vm`, `--som-home` to `CSOM/core-lib`, default `--heap 128`, and checks for `SOMCore.csp`.

### Obtaining Java SOM, PySOM, and SOM++ locally

[`scripts/setup-som-vms.sh`](scripts/setup-som-vms.sh) clones upstream repositories into **`som-vms/`** (gitignored), initializes **`core-lib`** submodules, and runs builds where possible (`ant jar` for **som-java**, CMake for **SOM++**). See [`som-vms/README.md`](som-vms/README.md) for **`SOM_VM`** / **`SOM_HOME`** examples.

```sh
./scripts/setup-som-vms.sh
```

Use `--no-build` to only clone, `--no-sompp` to skip SOM++, `--with-truffle` to clone TruffleSOM without building. Requires **git**; builds need **ant** (Java), **cmake** (SOM++).

## Prerequisites

- A SOM implementation with the [SOM standard library](https://github.com/SOM-st/SOM)
  - `Smalltalk/` (standard library)
  - `Examples/Benchmarks/` (benchmark classes including `BenchmarkHarness.som`)
- [ReBench](https://rebench.readthedocs.io/) (for automated benchmarking, optional)

## Running with SOM

The SOM standard library repository ([SOM-st/SOM](https://github.com/SOM-st/SOM)) contains the `Smalltalk/` standard library, `BenchmarkHarness.som`, and all individual benchmark classes (NBody, Json, DeltaBlue, CD, etc.) under `Examples/Benchmarks/`.

Clone the standard library if your SOM implementation does not bundle it:

```sh
git clone https://github.com/SOM-st/SOM.git
```

Then run with any SOM implementation (CSOM, SOM++, TruffleSOM, PySOM, RPySOM, etc.):

```sh
SOM_DIR=path/to/SOM
BENCH_DIR=path/to/SOM_warmup
CP="$("$BENCH_DIR/scripts/som-experiment-classpath.sh" "$SOM_DIR" "$BENCH_DIR")"

# Experiment (single-pass, shuffled order)
./som -cp "$CP" "$BENCH_DIR/Experiment/Experiment1.som"

# ExperimentStable (iterated, 100 iterations)
./som -cp "$CP" "$BENCH_DIR/ExperimentStable/ExperimentStable1.som" 100
```

(Equivalent explicit `-cp` lists appear in older docs; the script stays in sync with the required directories.)

For example, with CSOM (from this **SOM_warmup** repo root, with `CSOM/` built and `CSOM/core-lib` populated):

```sh
(cd CSOM && make)
cp="$(./scripts/som-experiment-classpath.sh ./CSOM/core-lib/ .)"
./CSOM/CSOM -H128 -cp "$cp" ./Experiment/Experiment1.som
```

The classpath script adds `Examples/AreWeFastYet/CD` (the `CD` benchmark is not under `Examples/Benchmarks/CD` on upstream SOM-st/SOM). If `CSOM/core-lib` does not contain that directory, the script also tries `./SOM/Examples/AreWeFastYet/CD`. **CSOM must use `CSOM/core-lib` as the library root** (built with `make` so `Smalltalk/SOMCore.csp` exists); do not point `-cp` at a standalone `SOM/` clone, or primitive `dlopen` will fail.

## Running with ReBench

### 1. Using the provided `rebench.conf`

The included [`rebench.conf`](rebench.conf) defines suites with `location: .` (run ReBench from this repository root, or set `location` to an absolute path). Put the classpath on your **executor** `args:` using the output of `scripts/som-experiment-classpath.sh`, then merge the suites into your project:

```yaml
executors:
    MySOM:
        path: /path/to/vm
        executable: som
        args: "-cp <output of som-experiment-classpath.sh>"

experiments:
    all:
        executions:
          - MySOM:
              suites:
                - experiment-shuffle
                - experiment-stable
```

The suite `command` fields are relative paths such as `Experiment/%(benchmark)s.som`; they are combined with `location` for the process working directory.

### 2. Integrating into an existing ReBench config

Import or copy the `experiment-shuffle` and `experiment-stable` suites from this repo’s `rebench.conf`, set `location` to this repository, and keep classpath on the executor as above. Older single-line `-cp` commands in `command:` are unnecessary if you use `location` plus executor `args`.

Then run:

```sh
rebench -df experiment.data rebench.conf
```

## Dependencies on BenchmarkHarness

All experiment classes inherit from `BenchmarkHarness`. With the classpath order above, `Experiment/BenchmarkHarness.som` is used; it implements the usual `benchmarkClass:`, `numIterations:`, `innerIterations:`, `doRuns:`, and `printAll:` protocol. If you load the standard library’s `Examples/Benchmarks/BenchmarkHarness.som` instead, keep the same protocol; timing primitives may differ (`ticks` vs `clock_monotonic` in `doRuns:`).

## License

See the individual `.som` files for license information.
