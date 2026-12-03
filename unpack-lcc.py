#!/usr/bin/env python3
"""Extract the pinned MCST distribution without modifying /opt."""
import argparse
import hashlib
import os
from pathlib import Path, PurePosixPath
import tarfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("archive", type=Path)
parser.add_argument("destination", type=Path)
args = parser.parse_args()
prefix = PurePosixPath("opt/mcst/lcc-1.31.05.e2k-v4.8c.linux-6.1")
with args.archive.open("rb") as f:
    digest = hashlib.file_digest(f, "sha256").hexdigest()
expected = "cfc18bdae5aaaef6c87d04e3388704d780acaaa3f89ce4a6b8bdf931b9aab9c8"
if digest != expected:
    raise SystemExit(f"Unexpected SHA-256: {digest}")
args.destination.mkdir(parents=True, exist_ok=True)

def keep(info, path):
    name = PurePosixPath(info.name)
    if not name.is_relative_to(prefix) or '..' in name.parts:
        raise ValueError(f"Unexpected archive path: {info.name}")
    if info.issym() and info.linkname.startswith("/"):
        target = PurePosixPath(info.linkname.removeprefix("/"))
        if not target.is_relative_to(prefix) or '..' in target.parts:
            raise ValueError(f"Unexpected absolute symlink: {info.linkname}")
        info = info.replace(linkname=os.path.relpath(target, name.parent))
    return tarfile.data_filter(info, path)

with tarfile.open(args.archive, mode="r:gz") as t:
    t.extractall(args.destination, filter=keep)
print(args.destination.resolve() / prefix)
