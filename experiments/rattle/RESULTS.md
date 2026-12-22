# Experiment evidence

Daily Motion baseline `47bc719b40a2c1827d32eba87fe38f2e0b415cc2`.
Rattle source pin `3237c1496bb7566637d2bacf51c67d8c984d4e56`.

## Conventional verification

The same kernel source passed 3,255 portable cases on Windows and Linux.
The suite also rejects four malformed sidecar inputs on each platform.
It compares 32 production Python admission cases, 1,216 cursor
checks, 2,006 production Dart rep-step calls, and one invalid receipt tag.
Cursor cases include the signed revision limit and repeated positions.
Rep steps cover both directions for every count from 0 through 1001,
plus the maximum `u16`. The acceptance oracle also checks receipt writes.
Its synthetic transaction adapter leaves PostgreSQL locking and rollback
outside the differential test.

Existing regressions passed with zero skips. Flutter passed 71 cases across
quick rep entry, sync and SQLite recovery. Python passed 54 contract and
recovery contract cases. PostgreSQL and physical-device acceptance remain
separate suites.

## AnTT verification

Pinned AnTT admitted 18 declarations with zero holes or rejections.
Eight named statements also passed a slow-kernel recheck with zero axioms
and zero native answers. Five establish that the model returns duplicate
for a matching accepted receipt, replays a stored terminal receipt,
rejects a mismatch, and refuses a fresh retired root. The fifth theorem
establishes that the modeled gate dispatches exactly when the receipt
is absent, the root is live, and the revisions agree. The three cursor
theorems establish that a successor advances, a replay of the same
position does not advance, and a gap of at least two positions requires
bootstrap. Their proofs recurse over unbounded natural positions.

On WSL, elaboration took 0.115 s and the eight rechecks took 0.257 s
including process launch. A fresh-cache negative control changed duplicate
to dispatch in the accepted-retry theorem and failed with a type mismatch.
The gate model uses categorical inputs and the cursor model uses
mathematical naturals. Refinement to Rattle source and executable
machine arithmetic remains open, along with executable memory safety,
transaction isolation and the distributed protocol.

The resumed checker build took 10m49s using the pinned Rust
`nightly-2026-08-15` and Cargo lockfile on a 7.7 GiB Linux guest. It used
two Cargo jobs, LTO disabled, 16 codegen units, and a Zig GNU host linker.
Overflow checks stayed enabled. The `antt` and `antt-core` binaries
occupied 60,676,184 and 7,075,008 bytes. Those figures measure the
checkers, separate from generated application binaries.

## Native Rattle reference build

Pinned stage0 compiled the shared source and generated assertion harness to
a 126,976-byte x86-64 Linux executable using `--unproved`. All 45 assertions
passed on each of five measured launches. The assertions cover 16 production
receipt decisions, 16 cursor pairs, 12 Dart rep-step boundaries and one
invalid receipt tag. Stage0 reported skips in upstream `core` and no
uncompiled function stubs in the resulting program.

The fresh single-job build took approximately 30m31s from compiler log
creation to executable emission. Median wall time for the 45-assertion
program was 0.409 ms with 18,372 KiB peak child RSS, including launch.
This is a fixed-input smoke workload. It gives evidence of native
executable interoperability on Linux. A comparable Rattle throughput
benchmark and a whole-program verified build remain open.

## Whole-program verification feasibility

The workstation has 15.9 GiB of physical memory. Its WSL guest exposes
7.7 GiB of RAM and 2 GiB of swap. Upstream documents a 32 GiB requirement
and an estimate of four to six hours on 12 cores for bootstrapping the
verifier. Stage0 name resolution for `std` alone needs about 17 GB
regardless of its per-job memory setting. No upstream GitHub release or
Actions artifact was available when checked on 22 December 2026. The
documented bootstrap is blocked on this host, so the experiment did not
produce executable contracts, a verifier verdict or a memory-safety
proof. The independent rechecker requires the claim, specifications and
proof artifacts from a proved build. The stage0 smoke executable cannot
supply them.
[Pinned bootstrap instructions](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/README.md#building-from-source) ·
[Stage0 limits](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/reference/stage0/README.md) ·
[Verdict recheck inputs](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/bootstrap/recheck/README.md)

On a dedicated x86-64 Linux AVX2 host that meets the bootstrap
requirements, use the pinned compiler and its
[external Bazel example](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/tests/outside)
to build the generated reference program in proved mode. The first
contract should establish that its total entry point returns zero for the
45 oracle cases. Then prove the receipt classification and cursor and
rep-step arithmetic properties over the kernels' machine input ranges.
Record the verifier output and require rejection of a deliberately
changed expected result. A positive build for the fixed corpus would
establish those cases, while the kernel contracts would address inputs
outside the corpus. Database and distributed synchronization invariants
still need separate evidence.

The [whole-program runner](verify_program.py) now prepares this build
without modifying the kernels. Local checks covered both workspace
modes, an inconsistent oracle fixture, a missing compiler, and
propagation of a simulated Bazel build error. Pinned Bazel 9.3.1 analyzed
the zero-exit target with `--nobuild` and executed zero build actions.
Neither workspace has produced a proved executable on this host.

## Portable benchmark

Intel Core i5-10400F. One warm-up and five measured subprocesses for
two million decisions. Both implementations produced checksum `3685715`.

| Host and runtime | Median wall time | Decisions/s | Peak child RSS |
| --- | ---: | ---: | ---: |
| WSL Ubuntu, Rust 1.93.1 executable | 0.008646 s | 231,307,465 | 18,604 KiB |
| WSL Ubuntu, Python 3.14.4 model | 0.315652 s | 6,336,096 | 18,780 KiB |
| Windows, Rust 1.98.1 DLL in Python 3.13.14 worker | 0.219163 s | 9,125,645 | Unmeasured |
| Windows, Python 3.13.14 model | 0.480239 s | 4,164,596 | Unmeasured |

The Linux portable executable took 0.666 s to compile and occupied
12,144,984 bytes, including the standard-library and distribution
toolchain overhead. The Windows portable DLL took 2.459 s to compile
and occupied 2,560 bytes. The Windows measurement includes Python
worker launch and dynamic loading. Linux RSS includes the child
launch path. These figures describe this small decision loop and its
test harness. Rattle decision throughput and end-to-end FastAPI latency
remain unmeasured.
