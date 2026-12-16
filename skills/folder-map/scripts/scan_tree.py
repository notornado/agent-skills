#!/usr/bin/env python3
"""Scan a project directory and output a clean JSON skeleton for folder-map's MAP_DATA.tree."""

import argparse
import json
import os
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


def scan_dir(path: str, prefix: str, depth: int, max_depth: int, ignores: set[str]):
    entries = []
    try:
        names = sorted(os.listdir(path), key=lambda s: s.lower())
    except OSError as exc:
        print(f"Warning: cannot list {path}: {exc}", file=sys.stderr)
        return entries

    for idx, name in enumerate(names):
        if name in ignores:
            continue
        full = os.path.join(path, name)
        is_dir = os.path.isdir(full) and not os.path.islink(full)
        node_id = f"{prefix}-{idx}"
        hidden = name.startswith(".")

        if is_dir:
            children = (
                scan_dir(full, node_id, depth + 1, max_depth, ignores)
                if depth < max_depth
                else []
            )
            node = {
                "id": node_id,
                "name": name,
                "type": "folder",
                "tag": "code",
                "open": depth == 0,
                "short": "TODO: 填写目录用途",
                "meta": f"{len(children)} 项",
                "desc": "TODO: 填写 1-2 句大白话说明",
                "children": children,
            }
            if hidden:
                node["hidden"] = True
            entries.append(node)
        else:
            try:
                sz = os.path.getsize(full)
            except OSError:
                sz = 0
            node = {
                "id": node_id,
                "name": name,
                "type": "file",
                "tag": "code",
                "short": "TODO: 填写文件用途",
                "meta": human_size(sz),
                "desc": "TODO: 填写 1-2 句大白话说明",
            }
            if hidden:
                node["hidden"] = True
            entries.append(node)

    return entries


def main():
    parser = argparse.ArgumentParser(description="Scan directory into folder-map JSON tree.")
    parser.add_argument("target", nargs="?", default=".", help="Target project directory")
    parser.add_argument("--max-depth", type=int, default=4, help="Maximum directory depth (default: 4)")
    parser.add_argument("--ignore", default="", help="Comma-separated extra names to ignore")
    args = parser.parse_args()

    target = os.path.abspath(args.target)
    if not os.path.isdir(target):
        print(f"Error: directory not found: {target}", file=sys.stderr)
        sys.exit(1)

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
            "children": scan_dir(target, "n", 1, args.max_depth, ignores),
        }
    ]
    print(json.dumps(tree, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
