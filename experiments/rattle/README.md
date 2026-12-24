# Rattle experiment

This isolated experiment evaluates three decisions already made by Daily Motion.
It uses synthetic fixtures and runs independently of app builds, API processes,
and deployment.

| Kernel | Existing behavior | Experiment boundary |
| --- | --- | --- |
| Receipt admission | [FastAPI accept path](../../services/api/src/daily_motion/sync.py) | Receipt precedence, retirement and revision comparison after the owner guard. Dispatch means the existing domain reducer may run. |
| Pull cursor step | [SQLite feed installer](../../apps/mobile/lib/data/sync_repository.dart) | One adjacent position, non-monotonic position or gap. Page shape, generation, retirement and atomic installation remain repository responsibilities. |
| Quick reps | [Dart workout domain](../../apps/mobile/lib/domain/workout.dart) | Parsed count and one-step direction. The value 1000 encodes Dart `null`. Text and locale handling stay in Dart. |

The receipt tags are 0 for absent, 1 for matching accepted, 2 for matching
terminal and 3 for mismatched. The six normal results are 0 for dispatch, 1 for
duplicate, 2 for replay, 3 for mismatch, 4 for retired and 5 for conflict. The
prototype also returns 6 for an unsupported tag. Root revisions use the
production range 0 through 2⁶³−1. The experiment takes body equality as an
input from the existing receipt logic.

## Reproduce the differential run

Start from the repository root with the normal API dev environment, Flutter
SDK and an optional Rust toolchain. Resolve the Flutter lock file once so
the experiment can import the actual Dart workout domain.

```sh
(cd apps/mobile && flutter pub get --enforce-lockfile)
python experiments/rattle/run.py test --dart "$(command -v dart)" --out experiments/rattle/build/portable
```

Use the API dev environment's Python interpreter for commands that take
`--dart`. On Windows, pass the SDK's `dart.exe` path. On Linux, the optional
Rust build needs a host C linker. The Windows x64 MSVC Rust toolchain uses
its bundled linker for a freestanding DLL when running this experiment.
The worker starts in a separate process and loads the DLL only for this run.

`generate-vectors` takes the same `--dart` and `--out` options as `test`.
It writes an `expected.json` fixture for a host that has Rust and Python
but lacks the Daily Motion SDKs. On that host, run
`test --vectors PATH --out experiments/rattle/build/portable`.

[The Python oracle](tests/production_oracle.py) calls the actual FastAPI
acceptance path with synthetic transaction rows and a reducer boundary.
[The Dart oracle](tests/dart_oracle.dart) invokes the production rep step.
The cursor oracle uses unbounded integer arithmetic. Existing Flutter
recovery tests exercise cursor error handling with SQLite. All three
portable kernels compile from [the same source](src/kernel.rt).

## Pinned Rattle toolchain

The [revision file](upstream.txt) pins upstream. The supported verified
target is x86-64 Linux. The full bootstrap needs AVX2, Rust, compiler
dependencies, 32 GiB of memory and an upstream estimate of four to six
hours on 12 cores. Stage0 can compile a small program with only `core`
using AnTT, but requires `--unproved`. Its backend theorem assumes
fault-free MIR. Use a dedicated Linux checkout to preserve upstream
symlinks and isolate the mount generator's build output. Each run creates
fresh working directories and caches.
[Pinned compiler instructions](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/README.md) ·
[Stage0 instructions](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/reference/stage0/README.md)

```sh
git clone https://github.com/anthropics/rattle.git /path/to/rattle
git -C /path/to/rattle checkout --detach "$(cat experiments/rattle/upstream.txt)"
(cd /path/to/rattle/antt && cargo build --locked --release -p antt -p antt-core)

# Generate assertions where the production SDKs are available.
python experiments/rattle/run.py generate-reference --dart "$(command -v dart)" --out experiments/rattle/build/reference

# Run these commands on Linux. Copy the generated directory there if needed.
python3 experiments/rattle/run.py verify-model --checkout /path/to/rattle \
  --antt /path/to/antt --core /path/to/antt-core --out experiments/rattle/build/proofs
python3 experiments/rattle/run.py reference --checkout /path/to/rattle \
  --antt /path/to/antt --out experiments/rattle/build/reference
```

For a trusted source archive downloaded and extracted from the exact upstream
commit, pass `--trusted-archive` to the two Linux commands. The flag attests
the provenance and unchanged contents of that extraction. Use a clean
Git checkout when you want the runner to verify the commit and worktree.
Keep Linux build and run volumes free of secrets and production data.

The reference harness generates a small program that returns zero after
all assertions pass. A nonzero assertion exit is its one-based index in
`expected.json`. Compiler output is saved to `reference.log`. It uses
absolute, space-free paths and an isolated AnTT cache. To repeat execution
without recompiling, use `reference-smoke --binary PATH` with that executable.
The proof runner
checks the [receipt gate](proofs/Gate.antt) and [cursor](proofs/Cursor.antt)
models, rechecks their eight statements with the slow kernel, and requires
the checker to reject a false receipt claim. Executable contracts, parser
behavior, database atomicity, authentication and distributed idempotency
require separate evidence.

## Whole-program verification

On a qualified x86-64 Linux host with AVX2 and 32 GiB of memory, follow
the pinned bootstrap instructions above to produce `rattle/build/rattle`.
Install Bazelisk as `bazel` and copy the trusted directory produced by
`generate-reference` to that host. The runner uses the Bazel version
from the pinned checkout.

```sh
python3 experiments/rattle/verify_program.py --checkout /path/to/rattle \
  --reference /path/to/generated-reference --out experiments/rattle/build/verified
```

The script prepares a fresh Bazel workspace, adds `#![total]` to the
generated program, requests a proved executable and checks that the
published ELF matches the verifier verdict before running the 45 assertions.
It leaves the workspace, compiler log, Bazel build events and verdict
available for inspection. The runtime assertions check the oracle results.
Use `--zero-exit-contract` to additionally ask Rattle to prove that all
assertions succeed. That contract is a candidate and may need explicit
kernel contracts or proof terms. An open goal fails the build.
Use `--prepare-only` to inspect either generated workspace without
running the verifier. The runner was exercised in preparation mode
on this workstation. A qualified host is still needed for either proved build.

## Performance

```sh
python3 experiments/rattle/run.py bench --out experiments/rattle/build/benchmark
```

The benchmark runs two million deterministic decisions per child process,
one warm-up and five measured runs. It checks a common sum before reporting
median wall time. Throughput includes process startup and the workload
generator. On Linux it reports peak child RSS from `wait4`. Treat this
as process-level memory, including the launch path. The Python baseline
implements the projected decision predicate. HTTP, authentication, database
latency and serialization are outside this benchmark.

See [measured results](RESULTS.md) and the [architecture decision](ADR.md).
