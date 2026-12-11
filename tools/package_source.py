"""Package committed source and evidence; exclude local saves and binaries."""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import subprocess
import tempfile
import zipfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--git", default="git")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]

    def git(*arguments):
        return subprocess.check_output([args.git, "-C", str(root), *arguments])

    if git("status", "--porcelain").strip():
        raise SystemExit("Commit the working tree before packaging a reproducible snapshot.")
    commit = git("rev-parse", "HEAD").decode().strip()
    output = (args.output or root / "builds" / "Wayfarer-Chapter1-Source.zip").resolve()
    if output.exists():
        raise SystemExit(f"Output already exists; choose a new filename: {output}")
    output.parent.mkdir(parents=True, exist_ok=True)
    prefix = "Wayfarer-Chapter1/"
    with tempfile.TemporaryDirectory(prefix="wayfarer-package-") as temporary:
        archive = Path(temporary) / "source.zip"
        git("archive", "--format=zip", f"--prefix={prefix}", f"--output={archive}", "HEAD")
        hashes = {}
        with zipfile.ZipFile(archive, "a", compression=zipfile.ZIP_DEFLATED) as package:
            for entry in package.infolist():
                path = PurePosixPath(entry.filename)
                if path.is_absolute() or ".." in path.parts:
                    raise SystemExit(f"Unsafe archive path: {path}")
                relative = path.relative_to(prefix.rstrip("/"))
                if relative.parts and relative.parts[0] in (".godot", ".git", "test-artifacts"):
                    raise SystemExit(f"Generated/private directory in archive: {relative}")
                if relative.suffix.lower() in (".exe", ".pck"):
                    raise SystemExit(f"Binary build in source archive: {relative}")
                if not entry.is_dir():
                    hashes[str(relative)] = hashlib.sha256(package.read(entry)).hexdigest()
            for required in ("project.godot", "README.md", "assets/LICENSES.md", "tools/verify.ps1"):
                if required not in hashes:
                    raise SystemExit(f"Missing source requirement: {required}")
            manifest = {"commit": commit, "kind": "Godot source snapshot",
                        "files_sha256": hashes}
            package.writestr(prefix + "SOURCE_SNAPSHOT.json", json.dumps(manifest, indent=2) + "\n")
            bad = package.testzip()
            if bad:
                raise SystemExit(f"Archive CRC failed: {bad}")
        with output.open("xb") as target, archive.open("rb") as source:
            while chunk := source.read(1024 * 1024):
                target.write(chunk)
    with output.open("rb") as source:
        digest = hashlib.file_digest(source, "sha256").hexdigest()
    output.with_suffix(".zip.sha256").write_text(f"{digest}  {output.name}\n", encoding="utf-8")
    print(f"SOURCE_PACKAGE: {output}\nCOMMIT: {commit}\nFILES: {len(hashes)}\nSHA256: {digest}")


if __name__ == "__main__":
    main()
