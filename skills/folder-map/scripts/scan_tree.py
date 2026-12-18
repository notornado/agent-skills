#!/usr/bin/env python3
"""Scan a project directory and output a clean JSON skeleton for folder-map's MAP_DATA.tree."""

import argparse
import json
import os
import stat
import sys

DEFAULT_IGNORES = {
    ".git",
    "node_modules",
    "__pycache__",
    ".venv",
    "venv",
    ".DS_Store",
    "Thumbs.db",
    "desktop.ini",
    ".next",
    ".nuxt",
    "dist",
    "build",
    ".cache",
    ".pytest_cache",
}


def human_size(num_bytes: int) -> str:
    if num_bytes < 1024:
        return f"{num_bytes} B"
    kb = num_bytes / 1024
    if kb < 1024:
        return f"{kb:.0f} KB" if kb >= 10 else f"{kb:.1f} KB"
    mb = kb / 1024
    return f"{mb:.1f} MB"


def is_link(info: os.stat_result) -> bool:
    """Also exclude Windows junctions and other reparse points."""
    return stat.S_ISLNK(info.st_mode) or bool(
        getattr(info, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT
    )


def scan_dir(path: str, prefix: str, depth: int, max_depth: int,
             ignores: set[str], rel: str = "", owner=None):
    entries = []
    try:
        names = sorted(os.listdir(path), key=lambda s: s.lower())
    except OSError as exc:
        print(f"Warning: cannot list {path}: {exc}", file=sys.stderr)
        if owner is not None:
            owner.update(meta="无法列出", scanStatus="unreadable")
        return entries

    for idx, name in enumerate(names):
        if name in ignores:
            continue
        full = os.path.join(path, name)
        relative = f"{rel}/{name}" if rel else name
        node = {
            "id": f"{prefix}-{idx}",
            "name": name,
            "type": "file",
            "tag": "code",
            "short": "TODO: 填写文件用途",
            "desc": "TODO: 填写 1-2 句大白话说明",
        }
        if name.startswith("."):
            node["hidden"] = True
        entries.append(node)

        try:
            info = os.lstat(full)
        except OSError as exc:
            print(f"Warning: cannot stat {full}: {exc}", file=sys.stderr)
            node.update(meta="无法读取属性", scanStatus="unreadable")
            continue

        if is_link(info):
            node.update(meta="软链接", link=True)
        elif stat.S_ISDIR(info.st_mode) and name.casefold().endswith(".app"):
            # Treat macOS apps as a single, non-openable item even on other OSes.
            node.update(meta="Mac 应用", scanStatus="package", short="应用程序包")
        elif stat.S_ISDIR(info.st_mode):
            node.update(type="folder", open=depth == 0, short="TODO: 填写目录用途", children=[])
            if depth >= max_depth:
                node.update(meta="深度受限", scanStatus="depth-limit")
            else:
                node["children"] = scan_dir(
                    full, node["id"], depth + 1, max_depth, ignores, relative, node
                )
                node.setdefault("meta", f"{len(node['children'])} 项")
        elif stat.S_ISREG(info.st_mode):
            # Only regular files get a linkable, unescaped, root-relative path.
            node.update(meta=human_size(info.st_size), path=relative)
        else:
            node.update(meta="特殊文件", scanStatus="special")

    return entries


def main():
    parser = argparse.ArgumentParser(description="Scan directory into folder-map JSON tree.")
    parser.add_argument("target", nargs="?", default=".", help="Target project directory")
    parser.add_argument("--max-depth", type=int, default=4, help="Maximum directory depth (default: 4)")
    parser.add_argument("--ignore", default="", help="Comma-separated extra names to ignore")
    args = parser.parse_args()

    target = os.path.abspath(args.target)
    try:
        info = os.lstat(target)
    except OSError as exc:
        parser.error(str(exc))
    if is_link(info) or not stat.S_ISDIR(info.st_mode):
        parser.error(f"expected a directory, not a link or file: {target}")
    if args.max_depth < 1:
        parser.error("--max-depth must be at least 1")

    ignores = set(DEFAULT_IGNORES)
    if args.ignore:
        ignores.update(x.strip() for x in args.ignore.split(",") if x.strip())

    root_name = os.path.basename(target) or target
    tree = [
        {
            "id": "root",
            "name": root_name,
            "type": "folder",
            "tag": "core",
            "open": True,
            "short": "TODO: 项目根目录概括",
            "meta": "根目录",
            "desc": "TODO: 项目整体一句话说明",
        }
    ]
    tree[0]["children"] = scan_dir(target, "n", 1, args.max_depth, ignores, owner=tree[0])

    # Keep file names readable in UTF-8 without letting them terminate a script tag.
    data = json.dumps(tree, ensure_ascii=False, indent=2)
    for char in "<>&\u2028\u2029":
        data = data.replace(char, f"\\u{ord(char):04x}")
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    print(data)


if __name__ == "__main__":
    main()
