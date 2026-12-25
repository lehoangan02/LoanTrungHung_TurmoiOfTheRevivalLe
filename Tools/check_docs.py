#!/usr/bin/env python3
"""Fails on broken links in the docs, and on code links in the pages meant for people."""
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
pages = [root / "README.md", root / "CLAUDE.md", *root.glob("Documents/**/*.md"), *root.glob("AgentDocs/**/*.md")]
problems = []
for page in pages:
    if "private-refs" in page.parts:
        continue
    for link in re.findall(r'(?:\]\(|(?:src|href)=")([^)"\s]+)', page.read_text(encoding="utf-8")):
        if re.match(r"[a-z]+:|#", link):
            continue
        target = (page.parent / link.split("#")[0]).resolve()
        name = page.relative_to(root)
        if not target.exists():
            problems.append(f"{name}: broken link {link}")
        elif name.parts[0] == "Documents" and target.suffix in (".lua", ".py"):
            problems.append(f"{name}: code link {link}")
print("\n".join(problems) or "docs ok")
sys.exit(1 if problems else 0)
