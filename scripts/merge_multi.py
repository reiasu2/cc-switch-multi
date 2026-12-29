"""Retry Git's content conflicts when Multi and upstream edited adjacent lines."""

from difflib import SequenceMatcher
from pathlib import Path
import subprocess


def edits(base, side):
    for op, start, end, left, right in SequenceMatcher(
        None, base, side, autojunk=False
    ).get_opcodes():
        if op != "equal":
            yield start, end, tuple(side[left:right])


def merge_adjacent(base, ours, theirs):
    if any(b"\0" in blob for blob in (base, ours, theirs)):
        return None
    lines = base.splitlines(keepends=True)
    # Half-open base ranges let insertions at either edge of a change survive.
    # Coalesce identical edits, but never guess the order of competing inserts.
    changes = set(edits(lines, ours.splitlines(keepends=True)))
    changes.update(edits(lines, theirs.splitlines(keepends=True)))
    result = []
    cursor = 0
    last_insert = None
    for start, end, replacement in sorted(changes):
        if start < cursor or start == end == last_insert:
            return None
        result.extend(lines[cursor:start])
        result.extend(replacement)
        cursor = end
        if start == end:
            last_insert = start
    result.extend(lines[cursor:])
    return b"".join(result)


def git(*args):
    return subprocess.check_output(
        ["git", *args], creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0)
    )


def resolve():
    entries = git(
        "ls-files", "--unmerged", "-z", "--",
        "src-tauri/tauri.conf.json", "src-tauri/src/*.rs",
        "src/*.ts", "src/*.tsx", "tests/*.ts", "tests/*.tsx",
    )
    files = {}
    for record in entries.split(b"\0"):
        if not record:
            continue
        metadata, path = record.split(b"\t", 1)
        mode, oid, stage = metadata.split()
        if mode == b"100644":
            files.setdefault(path.decode(), {})[int(stage)] = oid.decode()

    for path, stages in files.items():
        # Only ordinary three-way text conflicts, never adds, deletes or mode changes.
        if stages.keys() != {1, 2, 3}:
            continue
        merged = merge_adjacent(*(git("cat-file", "blob", stages[i]) for i in (1, 2, 3)))
        if merged is not None:
            Path(path).write_bytes(merged)
            git("--literal-pathspecs", "add", "--", path)
            print(f"Merged independent changes in {path}")


if __name__ == "__main__":
    resolve()
