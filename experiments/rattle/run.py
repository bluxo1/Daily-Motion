"""Run the optional Daily Motion experiment against synthetic data."""

import argparse
import json
import os
import random
import statistics
import subprocess
import sys
import tempfile
import time
from itertools import product
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
PIN = (HERE / "upstream.txt").read_text().strip()
MAX_REVISION = 2**63 - 1


def command(args, **kwargs):
    return subprocess.run(args, check=True, text=True, timeout=3600, **kwargs)


def build_portable(output):
    output.mkdir(parents=True, exist_ok=True)
    source = HERE / "integration" / "portable.rs"
    executable = output / "portable"
    flags = []
    if os.name == "nt":
        source = source.with_name("portable_dll.rs")
        executable = executable.with_suffix(".dll")
        sysroot = Path(
            command(
                ["rustc", "--print", "sysroot"], stdout=subprocess.PIPE
            ).stdout.strip()
        )
        linker = (
            sysroot
            / "lib"
            / "rustlib"
            / "x86_64-pc-windows-msvc"
            / "bin"
            / "rust-lld.exe"
        )
        flags = [
            "--crate-type=cdylib",
            "-C",
            f"linker={linker}",
            "-C",
            "linker-flavor=lld-link",
            "-C",
            "link-arg=/NOENTRY",
            "-C",
            "link-arg=/NODEFAULTLIB",
            "-C",
            "panic=abort",
            "-C",
            "lto=fat",
        ]
    start = time.perf_counter()
    command(
        [
            "rustc",
            "--edition=2024",
            "-C",
            "opt-level=3",
            "-C",
            "overflow-checks=yes",
            *flags,
            str(source),
            "-o",
            str(executable),
        ]
    )
    return executable, time.perf_counter() - start


def dart_results(dart, rows):
    mobile = ROOT / "apps" / "mobile"
    result = command(
        [
            str(dart),
            f"--packages={mobile / '.dart_tool' / 'package_config.json'}",
            str(HERE / "tests" / "dart_oracle.dart"),
        ],
        input=json.dumps(rows) + "\n",
        stdout=subprocess.PIPE,
    )
    return json.loads(result.stdout)


def vectors(dart, small=False):
    sys.path[:0] = [str(HERE / "tests"), str(ROOT / "services" / "api" / "src")]
    from production_oracle import production_result

    revisions = [(0, 0), (2, 3), (4, 2), (MAX_REVISION, MAX_REVISION)]
    if small:
        revisions = revisions[:2]
    cases = []
    for receipt, retired, (expected, current) in product(range(4), (0, 1), revisions):
        cases.append(
            (
                "gate",
                (receipt, retired, expected, current),
                production_result(receipt, bool(retired), expected, current),
            )
        )
    cases.append(("gate", (255, 0, 0, 0), 6))

    positions = [0, 1, MAX_REVISION - 1, MAX_REVISION]
    cursor_pairs = list(product(positions, repeat=2))
    if not small:
        rng = random.Random(7216)
        for _ in range(400):
            current = rng.randrange(MAX_REVISION - 2)
            cursor_pairs.extend((current, current + change) for change in (0, 1, 2))
    cases.extend(
        (
            "cursor",
            (current, following),
            1 if following <= current else 0 if following == current + 1 else 2,
        )
        for current, following in cursor_pairs
    )

    counts = [0, 1, 998, 999, 1000, 65535] if small else [*range(1002), 65535]
    repetitions = list(product(counts, (0, 1)))
    answers = dart_results(dart, [[str(v), 1 if inc else -1] for v, inc in repetitions])
    if len(repetitions) != len(answers):
        raise RuntimeError("Dart oracle returned an incomplete response")
    cases.extend(
        ("reps", args, 1000 if answer is None else answer)
        for args, answer in zip(repetitions, answers, strict=True)
    )
    return cases


def compare_portable(executable, cases):
    input_text = "".join(
        f"{name} {' '.join(map(str, arguments))}\n" for name, arguments, _ in cases
    )
    result = command(
        portable_invocation(executable), input=input_text, stdout=subprocess.PIPE
    )
    lines = result.stdout.splitlines()
    if len(lines) != len(cases):
        raise RuntimeError(f"Expected {len(cases)} responses, got {len(lines)}")
    for (name, inputs, expected), observed in zip(cases, map(int, lines), strict=True):
        if observed != expected:
            raise AssertionError(f"{name}{inputs}: expected {expected}, got {observed}")
    for invalid in ("gate 256 0 0 0", "cursor -1 0", "reps 3 2", "reps 0"):
        result = subprocess.run(
            portable_invocation(executable),
            input=invalid + "\n",
            capture_output=True,
            text=True,
            timeout=30,
            check=False,
        )
        if result.returncode == 0 or result.stdout:
            raise AssertionError(f"The portable protocol accepted {invalid!r}")


def portable_invocation(executable, *args):
    if executable.suffix == ".dll":
        return [sys.executable, str(__file__), "ffi-worker", str(executable), *args]
    return [str(executable), *args]


def ffi_worker(filename, iterations):
    from ctypes import CDLL, c_uint8, c_uint16, c_uint32, c_uint64

    library = CDLL(str(filename))
    exports = {
        "gate": (library.dm_gate, (c_uint8, c_uint8, c_uint64, c_uint64), c_uint8),
        "cursor": (library.dm_cursor, (c_uint64, c_uint64), c_uint8),
        "reps": (library.dm_reps, (c_uint16, c_uint8), c_uint16),
    }
    if iterations is not None:
        library.dm_benchmark.argtypes = [c_uint32]
        library.dm_benchmark.restype = c_uint64
        if not 0 < iterations <= 2**32 - 1:
            raise ValueError("Invalid workload size")
        print(library.dm_benchmark(iterations))
        return
    for line in sys.stdin:
        name, *args = line.split()
        function, argtypes, result = exports[name]
        values = [int(value) for value in args]
        for ctype, value in zip(argtypes, values, strict=True):
            if value != ctype(value).value:
                raise ValueError("Value does not fit the portable ABI")
        if (
            name == "gate"
            and values[1] not in (0, 1)
            or name == "reps"
            and values[1] not in (0, 1)
        ):
            raise ValueError("Invalid flag")
        function.argtypes = argtypes
        function.restype = result
        print(function(*values))


def source_for(cases):
    if len(cases) > 255:
        raise ValueError("Reference exit status supports at most 255 assertions")
    lines = [(HERE / "src" / "kernel.rt").read_text(), "fn main() -> u8 {"]
    for index, (name, inputs, expected) in enumerate(cases, start=1):
        function = {"gate": "gate", "cursor": "cursor_step", "reps": "rep_step"}[name]
        bool_index = {"gate": 1, "cursor": -1, "reps": 1}[name]
        formatted = [
            ("true" if value else "false") if i == bool_index else str(value)
            for i, value in enumerate(inputs)
        ]
        lines.append(
            f"    if {function}({', '.join(formatted)}) != {expected} {{ return {index}; }}"
        )
    return "\n".join([*lines, "    0", "}", ""])


def require_pin(checkout, trusted_archive):
    if (checkout / ".git").exists():
        revision = command(
            ["git", "-C", str(checkout), "rev-parse", "HEAD"], stdout=subprocess.PIPE
        ).stdout.strip()
        if revision != PIN:
            raise RuntimeError(f"Expected {PIN}, got {revision}")
        status = command(
            [
                "git",
                "-C",
                str(checkout),
                "status",
                "--porcelain",
                "--untracked-files=all",
            ],
            stdout=subprocess.PIPE,
        ).stdout
        if status:
            raise RuntimeError("Use a clean pinned Rattle checkout")
    elif not trusted_archive or checkout.name != f"rattle-{PIN}":
        raise RuntimeError(
            "Use a pinned Git checkout or explicitly attest the source archive"
        )


def reference_build(checkout, antt, output, trusted_archive):
    import platform

    if sys.platform != "linux" or platform.machine() != "x86_64":
        raise RuntimeError("The pinned reference compiler targets Linux x86-64")
    require_pin(checkout, trusted_archive)
    compiler = checkout / "rattle" / "reference" / "stage0" / "stage0.sh"
    core = checkout / "rattle" / "library" / "core" / "src" / "lib.rt"
    if any(char.isspace() for char in str(core) + str(output)):
        raise RuntimeError(
            "The reference compiler manifest requires paths without spaces"
        )
    source = (output / "main.rt").read_bytes()
    output = Path(tempfile.mkdtemp(prefix="stage0-", dir=output))
    (output / "main.rt").write_bytes(source)
    manifest = output / "crates"
    manifest.write_text(f"core {core}\napp {output / 'main.rt'}\n")
    executable = output / "reference"
    start = time.perf_counter()
    environment = {
        "PATH": os.environ["PATH"],
        "ANTT": str(antt),
        "JOBS": "1",
        "WORK": str(output / "reference-work"),
        "ANTT_CACHE_DIR": str(output / "reference-cache"),
    }
    log_path = output / "reference.log"
    print(f"Reference compiler log: {log_path}", flush=True)
    with log_path.open("w") as log:
        command(
            [str(compiler), "--unproved", str(manifest), str(executable)],
            cwd=output,
            env=environment,
            stdout=log,
            stderr=subprocess.STDOUT,
        )
    print(
        f"Reference build (--unproved): {time.perf_counter() - start:.3f}s, "
        f"{executable.stat().st_size} bytes"
    )
    print(f"Reference executable: {executable}")
    reference_smoke(executable)


def verify_model(checkout, antt, core, output, trusted_archive):
    require_pin(checkout, trusted_archive)
    output.mkdir(parents=True, exist_ok=True)
    project = Path(tempfile.mkdtemp(prefix="model-", dir=output))
    source = project / "src"
    source.mkdir()
    for proof in (HERE / "proofs").glob("*.antt"):
        (source / proof.name).write_bytes(proof.read_bytes())
    (project / "antt-project.json").write_text(
        json.dumps(
            {"name": "DailyMotion", "mounts": {"std": str(checkout / "antt" / "lib")}}
        )
    )
    cache = project / "cache"
    environment = {"PATH": os.environ["PATH"], "ANTT_CACHE_DIR": str(cache)}
    start = time.perf_counter()
    with (project / "check.log").open("w") as log:
        command(
            [str(antt), "check", "src"],
            cwd=project,
            env=environment,
            stdout=log,
            stderr=subprocess.STDOUT,
        )
    print(
        f"AnTT model checked in {time.perf_counter() - start:.3f}s. Log: {project / 'check.log'}"
    )
    start = time.perf_counter()
    with (project / "slow.log").open("w") as log:
        for name in (
            "Gate.accepted_retry",
            "Gate.terminal_retry",
            "Gate.mismatched_retry",
            "Gate.retired_fresh",
            "Gate.dispatch_only_fresh",
            "Cursor.successor_advances",
            "Cursor.replay_does_not_advance",
            "Cursor.gaps_require_bootstrap",
        ):
            command(
                [str(core), "--show", f"DailyMotion.{name}", str(cache)],
                cwd=project,
                env=environment,
                stdout=log,
                stderr=subprocess.STDOUT,
            )
    print(
        f"Slow-kernel rechecks took {time.perf_counter() - start:.3f}s. Log: {project / 'slow.log'}"
    )
    bad = Path(tempfile.mkdtemp(prefix="negative-", dir=output))
    (bad / "src").mkdir()
    (bad / "antt-project.json").write_bytes(
        (project / "antt-project.json").read_bytes()
    )
    for proof in source.glob("*.antt"):
        (bad / "src" / proof.name).write_bytes(proof.read_bytes())
    theorem = (source / "Gate.antt").read_text(encoding="utf-8")
    (bad / "src" / "Gate.antt").write_text(
        theorem.replace(
            "decide accepted r e ≡ duplicate", "decide accepted r e ≡ dispatch", 1
        ),
        encoding="utf-8",
    )
    result = subprocess.run(
        [str(antt), "check", "src"],
        cwd=bad,
        env={**environment, "ANTT_CACHE_DIR": str(bad / "cache")},
        capture_output=True,
        text=True,
        encoding="utf-8",
        timeout=120,
        check=False,
    )
    diagnostic = result.stdout + result.stderr
    (bad / "check.log").write_text(diagnostic, encoding="utf-8")
    if result.returncode != 1 or "TypeMismatch: in `accepted_retry`" not in diagnostic:
        raise AssertionError(
            f"False receipt theorem was not rejected as expected. See {bad / 'check.log'}"
        )
    print(f"False dispatch claim rejected. Log: {bad / 'check.log'}")


def python_workload(iterations):
    total = 0
    for i in range(iterations):
        receipt = i & 3
        revision = i % 1021
        current = revision + (i % 7 == 0)
        if receipt:
            total += receipt
        elif i % 5 == 0:
            total += 4
        elif revision != current:
            total += 5
    return total


def measure(args, **kwargs):
    start = time.perf_counter()
    if not hasattr(os, "wait4"):
        value = command(args, stdout=subprocess.PIPE, **kwargs).stdout
        return value, time.perf_counter() - start, None
    with tempfile.TemporaryFile() as output:
        with subprocess.Popen(args, stdout=output, **kwargs) as process:
            _, status, usage = os.wait4(process.pid, 0)
            process.returncode = os.waitstatus_to_exitcode(status)
            if process.returncode:
                raise subprocess.CalledProcessError(process.returncode, args)
        output.seek(0)
        return (
            output.read().decode("ascii"),
            time.perf_counter() - start,
            usage.ru_maxrss,
        )


def reference_smoke(executable):
    invocation = [str(executable)]
    options = {"cwd": executable.parent, "env": {}, "stdin": subprocess.DEVNULL}
    command(invocation, **options)
    measured = [measure(invocation, **options) for _ in range(5)]
    median = statistics.median(seconds for _, seconds, _ in measured)
    peak = max(rss for _, _, rss in measured)
    print(
        f"Reference harness: 5 runs succeeded, median={median:.6f}s, "
        f"peak child RSS={peak} KiB. This measures launch plus assertions."
    )


def benchmark(executable, iterations, samples):
    workload = {
        "Rust frontend of shared source": portable_invocation(
            executable, str(iterations)
        ),
        "Python decision model": [
            sys.executable,
            str(__file__),
            "worker",
            str(iterations),
        ],
    }
    checksum = python_workload(iterations)
    print(f"iterations={iterations} samples={samples} checksum={checksum}")
    for name, invocation in workload.items():
        warmup, _, _ = measure(invocation)
        measured = [measure(invocation) for _ in range(samples)]
        if int(warmup) != checksum or any(
            int(result) != checksum for result, _, _ in measured
        ):
            raise RuntimeError("Benchmark workloads disagreed")
        median = statistics.median(elapsed for _, elapsed, _ in measured)
        rss = [peak for _, _, peak in measured if peak is not None]
        print(
            f"{name}: median={median:.6f}s throughput={iterations / median:,.0f}/s "
            f"peak child RSS={max(rss) if rss else 'unmeasured'}"
            f"{' KiB on Linux' if rss else ''}"
        )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_subparsers(dest="action", required=True)
    for name in ("generate-vectors", "generate-reference"):
        action = actions.add_parser(name)
        action.add_argument("--dart", type=Path, required=True)
        action.add_argument("--out", type=Path, required=True)
    test = actions.add_parser("test")
    inputs = test.add_mutually_exclusive_group(required=True)
    inputs.add_argument("--dart", type=Path)
    inputs.add_argument("--vectors", type=Path)
    test.add_argument("--out", type=Path, required=True)
    reference = actions.add_parser("reference")
    for name in ("checkout", "antt", "out"):
        reference.add_argument(f"--{name}", type=Path, required=True)
    reference.add_argument("--trusted-archive", action="store_true")
    smoke = actions.add_parser("reference-smoke")
    smoke.add_argument("--binary", type=Path, required=True)
    proof_args = actions.add_parser("verify-model")
    for name in ("checkout", "antt", "core", "out"):
        proof_args.add_argument(f"--{name}", type=Path, required=True)
    proof_args.add_argument("--trusted-archive", action="store_true")
    bench = actions.add_parser("bench")
    bench.add_argument("--out", type=Path, required=True)
    bench.add_argument("--iterations", type=int, default=2_000_000)
    bench.add_argument("--samples", type=int, default=5)
    worker = actions.add_parser("worker", help=argparse.SUPPRESS)
    worker.add_argument("iterations", type=int)
    ffi = actions.add_parser("ffi-worker", help=argparse.SUPPRESS)
    ffi.add_argument("library", type=Path)
    ffi.add_argument("iterations", type=int, nargs="?")
    args = parser.parse_args()
    if args.action == "worker":
        print(python_workload(args.iterations))
        return
    if args.action == "ffi-worker":
        ffi_worker(args.library, args.iterations)
        return
    if args.action == "reference-smoke":
        if sys.platform != "linux":
            parser.error("The pinned reference executable targets Linux")
        reference_smoke(args.binary.resolve())
        return
    output = args.out.resolve()
    if args.action == "reference":
        reference_build(
            args.checkout.resolve(), args.antt.resolve(), output, args.trusted_archive
        )
    elif args.action == "verify-model":
        verify_model(
            args.checkout.resolve(),
            args.antt.resolve(),
            args.core.resolve(),
            output,
            args.trusted_archive,
        )
    elif args.action in ("generate-vectors", "generate-reference"):
        reference_cases = args.action == "generate-reference"
        cases = vectors(args.dart, small=reference_cases)
        output.mkdir(parents=True, exist_ok=True)
        if reference_cases:
            (output / "main.rt").write_text(source_for(cases))
        (output / "expected.json").write_text(json.dumps(cases, indent=2) + "\n")
        print(f"Generated {len(cases)} oracle rows in {output}")
    else:
        executable, seconds = build_portable(output)
        if args.action == "test":
            cases = (
                vectors(args.dart)
                if args.dart
                else json.loads(args.vectors.read_text())
            )
            compare_portable(executable, cases)
            print(
                f"Passed {len(cases)} portable cases and 4 malformed-input checks. "
                "No Rattle verification was run."
            )
        else:
            if not 0 < args.iterations <= 2**32 - 1 or args.samples <= 0:
                parser.error(
                    "Benchmark requires positive samples and a positive u32 iteration count"
                )
            print(
                f"Portable compile={seconds:.3f}s executable={executable.stat().st_size} bytes"
            )
            benchmark(executable, args.iterations, args.samples)


if __name__ == "__main__":
    main()
