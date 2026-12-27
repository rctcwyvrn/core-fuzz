"""Generate janestreet-lock.json from a checkout of janestreet/opam-repository.

usage: gen_lock.py OPAM_REPO_DIR VERSION ROOT_PACKAGE... > janestreet-lock.json
"""

import json
import re
import sys
from pathlib import Path


def parse_opam(text):
    depends = re.search(r"^depends:\s*\[(.*?)^\]", text, re.S | re.M)
    body = re.sub(r"\{[^}]*\}", "", depends.group(1)) if depends else ""
    url_section = text[text.index("url {") :]
    return {
        "url": re.search(r'"(https://[^"]+)"', url_section).group(1),
        "sha256": re.search(r"sha256=([0-9a-f]{64})", url_section).group(1),
        "deps": sorted(re.findall(r'"([^"]+)"', body)),
    }


def closure(repo, version, roots):
    packages, todo = {}, list(roots)
    while todo:
        name = todo.pop()
        opam = repo / "packages" / name / f"{name}.{version}" / "opam"
        if name in packages or not opam.exists():
            continue  # already done, or not a Jane Street package
        packages[name] = parse_opam(opam.read_text())
        todo += packages[name]["deps"]
    return dict(sorted(packages.items()))


if __name__ == "__main__":
    repo, version, *roots = sys.argv[1:]
    # The roots come from this tree, not from the lock.
    packages = closure(Path(repo), version, roots)
    for root in roots:
        packages.pop(root, None)
    json.dump({"version": version, "packages": packages}, sys.stdout, indent=1)
    print()
