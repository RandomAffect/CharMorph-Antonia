#!/usr/bin/env python3
"""Build the Antonia release ZIP from a committed CharMorph-db checkout."""

import argparse
from io import BytesIO
from pathlib import Path, PurePosixPath
import subprocess
import tarfile
from tempfile import TemporaryDirectory
import time
import zipfile


MODEL_TREE = PurePosixPath("characters/antonia")
CONFIG = PurePosixPath("config.yaml")
TWEAK_INCLUDE = b"../../tweaks/rigify_extended.yaml"
SHARED_TWEAKS = ("rigify_extended.yaml", "eyes.yaml", "cheeks.yaml", "bendy-lips.yaml")


def git(database, *args):
    return subprocess.check_output(("git", "-C", str(database), *args))


def release_files(database, revision):
    files = {}
    archive = git(database, "archive", revision, str(MODEL_TREE))
    with tarfile.open(fileobj=BytesIO(archive)) as source:
        for member in source:
            if member.isdir():
                continue
            name = PurePosixPath(member.name).relative_to(MODEL_TREE)
            if not member.isfile() or any(part in ("", ".", "..") or "\\" in part or ":" in part
                                          for part in name.parts):
                raise ValueError(f"Unsupported Antonia source path {member.name}")
            if name.suffix.lower() in (".blend1", ".blend2"):
                continue
            with source.extractfile(member) as stream:
                files[name] = stream.read()

    if files[CONFIG].count(TWEAK_INCLUDE) != 1:
        raise ValueError("Antonia's shared Rigify include differs from the release layout")
    files[CONFIG] = files[CONFIG].replace(TWEAK_INCLUDE, b"tweaks/shared/rigify_extended.yaml")
    for name in SHARED_TWEAKS:
        target = PurePosixPath("tweaks/shared") / name
        if target in files:
            raise ValueError(f"A shared tweak would overwrite {target}")
        files[target] = git(database, "show", f"{revision}:tweaks/{name}")

    if len(files) != len({str(name).casefold() for name in files}):
        raise ValueError("Antonia source paths collide on case-insensitive systems")
    return files


def build(database, output):
    revision = git(database, "rev-parse", "HEAD").decode("ascii").strip()
    timestamp = int(git(database, "show", "-s", "--format=%ct", revision))
    files = release_files(database, revision)

    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=output.parent) as temporary:
        staged = Path(temporary) / output.name
        with zipfile.ZipFile(staged, "w") as release:
            release.comment = f"CharMorph-db {revision}\n".encode("ascii")
            for name, data in sorted(files.items()):
                if data.startswith(b"version https://git-lfs.github.com/spec/v1\n"):
                    raise ValueError(f"Antonia source contains an unresolved LFS pointer at {name}")
                info = zipfile.ZipInfo(str(PurePosixPath("antonia") / name), time.gmtime(timestamp)[:6])
                info.external_attr = 0o100644 << 16
                release.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=6)
        with zipfile.ZipFile(staged) as release:
            if bad_file := release.testzip():
                raise ValueError(f"Antonia archive failed its CRC check at {bad_file}")
        staged.replace(output)
    print(f"{output} from CharMorph-db {revision} ({len(files)} files)")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("database", type=Path, help="CharMorph-db checkout with HEAD at the release commit")
    parser.add_argument("output", type=Path, help="destination for antonia.zip")
    args = parser.parse_args()
    try:
        build(args.database, args.output)
    except (KeyError, OSError, ValueError, subprocess.CalledProcessError) as exc:
        parser.exit(1, f"{parser.prog}: {exc}\n")


if __name__ == "__main__":
    main()
