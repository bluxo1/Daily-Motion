"""Prepare and verify the synthetic Rattle program on a qualified Linux host."""

import argparse
import hashlib
import json
import os
import platform
import re
import subprocess
import tempfile
from pathlib import Path

from run import PIN, require_pin, source_for


def prepare(checkout, reference, output, zero_exit_contract):
    cases = json.loads((reference / "expected.json").read_text(encoding="utf-8"))
    source = source_for(cases)
    if len(cases) != 45 or source != (reference / "main.rt").read_text(
        encoding="utf-8"
    ):
        raise ValueError("Provide the unchanged 45-case generate-reference bundle")

    if zero_exit_contract:
        kernels, signature, assertions = source.partition("\nfn main() -> u8 {")
        if not signature:
            raise ValueError("The reference entry point has changed")
        source = (
            kernels + "\nfn main() -> u8\n    ensures { result ≡ 0 }\n{" + assertions
        )

    output.mkdir(parents=True, exist_ok=True)
    project = Path(tempfile.mkdtemp(prefix="proved-", dir=output))
    (project / "src").mkdir()
    (project / "proofs").mkdir()
    (project / "src" / "main.rt").write_text("#![total]\n" + source, encoding="utf-8")
    (project / "expected.json").write_bytes((reference / "expected.json").read_bytes())
    (project / "proofs" / "Lib.antt").write_text(
        "pub from Rattle.core.specs.Lemmas.Auto use auto as default_tactic\n",
        encoding="utf-8",
    )
    upstream = checkout / "rattle"
    # Upstream registers this Rust toolchain only when it is the root module.
    module_config = (upstream / "MODULE.bazel").read_text(encoding="utf-8")
    rust_dep = re.search(
        r'^bazel_dep\(name = "rules_rust"[^\n]*\)$', module_config, re.MULTILINE
    )
    toolchain = re.search(
        r"^rust = use_extension\([^\n]+\)\nrust\.toolchain\(\n.*?\n"
        r'use_repo\(rust, "rust_toolchains"\)$',
        module_config,
        re.MULTILINE | re.DOTALL,
    )
    if rust_dep is None or toolchain is None:
        raise ValueError("The pinned Rattle Rust toolchain declaration has changed")
    (project / ".bazelversion").write_bytes((upstream / ".bazelversion").read_bytes())
    (project / "MODULE.bazel").write_text(
        'module(name = "daily_motion_rattle")\n'
        'bazel_dep(name = "rattle")\n'
        'local_path_override(module_name = "rattle", '
        f"path = {json.dumps(upstream.as_posix(), ensure_ascii=False)})\n"
        f"{rust_dep[0]}\n{toolchain[0]}\n"
        'register_toolchains("@rust_toolchains//:all")\n',
        encoding="utf-8",
    )
    (project / "BUILD.bazel").write_text(
        'load("@rattle//bazel:rules.bzl", "rattle_binary")\n'
        'rattle_binary(name = "program", deps = ["@rattle//library/std"], proved = True)\n',
        encoding="utf-8",
    )
    return project


def verify(checkout, project):
    if platform.system() != "Linux" or platform.machine() != "x86_64":
        raise RuntimeError("Whole-program verification requires x86-64 Linux")
    if "avx2" not in Path("/proc/cpuinfo").read_text().split():
        raise RuntimeError("The pinned Rattle compiler requires AVX2")
    compiler = checkout / "rattle" / "build" / "rattle"
    if not compiler.is_file() or not os.access(compiler, os.X_OK):
        raise RuntimeError("Bootstrap the pinned compiler before running verification")

    bazel = ["bazel", "--ignore_all_rc_files"]
    actual = subprocess.check_output(
        [*bazel, "version", "--gnu_format"], cwd=project, text=True
    ).strip()
    expected = "bazel " + (project / ".bazelversion").read_text().strip()
    if actual != expected:
        raise RuntimeError(f"Expected {expected}, got {actual}")

    log_path = project / "verification.log"
    print(f"Verifier log: {log_path}", flush=True)
    with log_path.open("w", encoding="utf-8") as log:
        print(f"Rattle {PIN} with {actual}", file=log, flush=True)
        subprocess.run(
            [
                *bazel,
                "build",
                "--define=checked=off",
                "--@rules_rust//rust/toolchain/channel=nightly",
                "--incompatible_strict_action_env",
                "--sandbox_default_allow_network=false",
                "--verbose_failures",
                "--build_event_json_file=build-events.json",
                "//:program",
            ],
            cwd=project,
            stdout=log,
            stderr=subprocess.STDOUT,
            check=True,
        )
        executable = project / "bazel-bin" / "program"
        binary = executable.read_bytes()
        verdict = executable.with_suffix(".verdict")
        if not binary.startswith(b"\x7fELF") or binary != verdict.read_bytes():
            raise RuntimeError("The published executable must match the proved verdict")
        print(
            f"Verdict SHA-256: {hashlib.sha256(binary).hexdigest()}",
            file=log,
            flush=True,
        )
        result = subprocess.run(
            [str(executable)],
            cwd=project,
            stdout=log,
            stderr=subprocess.STDOUT,
            timeout=10,
            check=False,
        )
        if result.returncode:
            raise RuntimeError(
                f"Reference program exited with status {result.returncode}"
            )
        print("Reference program passed all 45 runtime assertions", file=log)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("checkout", "reference", "out"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    parser.add_argument("--prepare-only", action="store_true")
    parser.add_argument("--zero-exit-contract", action="store_true")
    parser.add_argument("--trusted-archive", action="store_true")
    args = parser.parse_args()
    try:
        checkout = args.checkout.resolve()
        require_pin(checkout, args.trusted_archive)
        project = prepare(
            checkout,
            args.reference.resolve(),
            args.out.resolve(),
            args.zero_exit_contract,
        )
        print(f"Prepared workspace: {project}", flush=True)
        if args.prepare_only:
            print("Preparation complete. Verification has not run.")
        else:
            verify(checkout, project)
            print("Proved build and 45 runtime assertions passed.")
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
