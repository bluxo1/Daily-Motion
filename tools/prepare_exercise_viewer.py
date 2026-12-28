"""Build and bundle the pinned upstream viewer without rewriting its data."""

import argparse
import hashlib
import json
import shutil
import subprocess
import tarfile
import urllib.request
from pathlib import Path
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
COMMIT = "39726b02589a2a7ff136323a9f1ab55918089aee"  # v2.1.1
ARCHIVE_SHA256 = "8bd9eac1b049e4c8b3c6291e0572e0284ba3e3c3011f0c089227a027b0cef92d"
URL = f"https://codeload.github.com/cihataykas/talktofit-3d-exercises/tar.gz/{COMMIT}"
NODE_VERSION = "v24.20.0"


def digest(path: Path) -> str:
    with path.open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()


def verify_data(data: Path, bundle: Path) -> None:
    catalog = json.loads((data / "catalog.json").read_text(encoding="utf-8"))
    ids = {exercise["id"] for exercise in catalog}
    if len(catalog) != 680 or len(ids) != 680:
        raise RuntimeError("Expected 680 unique upstream exercises")
    for folder in ("clips", "rigs", "skins", "equipment"):
        source = data / folder
        output = bundle / folder
        originals = {p.relative_to(source) for p in source.rglob("*") if p.is_file()}
        copied = {p.relative_to(output) for p in output.rglob("*") if p.is_file()}
        if not originals or originals != copied:
            raise RuntimeError(f"Upstream {folder} files are missing")
        for path in originals:
            if digest(source / path) != digest(output / path):
                raise RuntimeError(f"Upstream asset bytes changed: {folder}/{path}")
    expected = {f"{exercise}-{body}.bin" for exercise in ids for body in ("male", "female")}
    if {p.name for p in (data / "clips").glob("*.bin")} != expected:
        raise RuntimeError("Expected one original clip per exercise and body")
    if digest(data / "catalog.json") != digest(bundle / "catalog.json"):
        raise RuntimeError("Upstream catalog bytes changed")


def prepare(archive: Path | None, *, upstream_checks: bool) -> None:
    node = shutil.which("node")
    npm = shutil.which("npm")
    if (
        not node
        or not npm
        or subprocess.check_output([node, "--version"], text=True).strip() != NODE_VERSION
    ):
        raise RuntimeError(f"Install Node.js {NODE_VERSION} with npm")
    scratch = ROOT / ".tools" / "exercise-viewer"
    scratch.mkdir(parents=True, exist_ok=True)
    if archive is None:
        archive = scratch / f"{COMMIT}.tar.gz"
        if not archive.exists():
            pending = archive.with_suffix(".download")
            with urllib.request.urlopen(URL, timeout=120) as response, pending.open("wb") as out:
                shutil.copyfileobj(response, out)
            if digest(pending) != ARCHIVE_SHA256:
                raise RuntimeError("Upstream archive digest mismatch")
            pending.replace(archive)
    if digest(archive) != ARCHIVE_SHA256:
        raise RuntimeError("Upstream archive digest mismatch")
    with TemporaryDirectory(dir=scratch) as directory:
        with tarfile.open(archive, "r:gz") as content:
            content.extractall(directory, filter="data")
        upstream = Path(directory) / f"talktofit-3d-exercises-{COMMIT}"
        subprocess.run([npm, "ci", "--no-audit", "--no-fund"], cwd=upstream, check=True)
        if upstream_checks:
            subprocess.run([npm, "run", "lint"], cwd=upstream, check=True)
            subprocess.run([npm, "test"], cwd=upstream, check=True)
        # Keep the existing iOS minimum. This only sets the JavaScript compilation target.
        subprocess.run(
            [npm, "run", "build", "--", "--target", "safari16"], cwd=upstream, check=True
        )
        bundle = upstream / "web" / "dist"
        if not (bundle / "index.html").is_file():
            raise RuntimeError("Upstream web viewer entry point is missing")
        verify_data(upstream / "data", bundle)
        shutil.copyfile(upstream / "LICENSE", bundle / "TALKTOFIT-LICENSE.txt")
        shutil.copyfile(
            upstream / "node_modules" / "three" / "LICENSE", bundle / "THREE-LICENSE.txt"
        )
        shutil.copyfile(
            upstream / "node_modules" / "vite" / "LICENSE.md", bundle / "VITE-LICENSE.md"
        )
        if not (bundle / "equipment" / "gym3d-LICENSE.txt").is_file():
            raise RuntimeError("Upstream gym3d attribution is missing")

        assets = ROOT / "apps" / "mobile" / "assets"
        assets.mkdir(parents=True, exist_ok=True)
        target = assets / "talktofit"
        if (
            not assets.resolve().is_relative_to(ROOT)
            or target.resolve() != assets.resolve() / target.name
        ):
            raise RuntimeError("Viewer assets must stay inside this worktree")
        if target.exists():
            shutil.rmtree(target)
        shutil.move(bundle, target)
        size = sum(p.stat().st_size for p in target.rglob("*") if p.is_file())
        print(f"TalkToFit v2.1.1 bundled: 680 exercises, 1,360 clips, {size:,} bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path, help="Reuse an archive with the pinned digest")
    parser.add_argument(
        "--upstream-checks", action="store_true", help="Run the upstream lint and tests"
    )
    args = parser.parse_args()
    prepare(args.archive, upstream_checks=args.upstream_checks)
