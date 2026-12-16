#!/usr/bin/env python3
"""Catch common write attempts even if a sandbox denies them before a snapshot changes."""
from pathlib import Path
import re
import sys

forbidden = re.compile(
    r'\b(?:O_(?:WRONLY|RDWR|CREAT|TRUNC|APPEND)|forWritingTo|forUpdating|fileHandleForWriting)\b'
    r'|\b(?:write|pwrite|writev|fwrite|fopen|freopen|creat|truncate|ftruncate|unlink|unlinkat|'
    r'remove|rename|renameat|mkdir|rmdir|chmod|chown|chflags|setxattr|removexattr|utimes|'
    r'copyfile|clonefile|symlink|link|createFile|createDirectory|removeItem|moveItem|'
    r'copyItem|replaceItemAt|setAttributes|setResourceValues|createSymbolicLink|linkItem|'
    r'CGImageDestinationCreateWithURL|Process)\s*\('
)
# Dictionary/Set removal is part of consuming candidate counts.
collection = re.compile(r'\bunused\.remove\(')
errors = []
for source in sorted(Path(__file__).resolve().parents[1].joinpath("Sources/Verification").rglob("*.swift")):
    for number, line in enumerate(source.read_text().splitlines(), 1):
        code = collection.sub("", line.split("//", 1)[0])
        if forbidden.search(code):
            errors.append(f"{source.name}:{number}: review possible file mutation: {line.strip()}")
if errors:
    sys.exit("\n".join(errors))
print("PASS no recognized file mutation APIs in Verification")
