#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# MODULE: Probe Resource Route
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0
"""Execute the ROUTER.md resource selection for one prompt.

Usage: python3 probe-resource-route.py "prompt"
Output: JSON with the selected intent and resource paths.
"""

import json
import re
import sys
from pathlib import Path


def _router_namespace(router_path: Path) -> dict:
    """Load the router pseudocode without calling its undefined load hook."""
    text = router_path.read_text(encoding="utf-8")
    blocks = re.findall(r"```python\n(.*?)```", text, re.DOTALL)
    if len(blocks) != 1:
        raise ValueError(f"expected one Python router block in {router_path}")
    namespace = {"__file__": str(router_path)}
    exec(compile(blocks[0], str(router_path), "exec"), namespace)
    return namespace


def _main() -> int:
    """Print the selected intent and resources for the prompt argument."""
    if len(sys.argv) != 2:
        print(f"usage: {Path(sys.argv[0]).name} \"prompt\"", file=sys.stderr)
        return 2
    skill_root = Path(__file__).resolve().parent.parent
    namespace = _router_namespace(skill_root / "ROUTER.md")
    prompt = sys.argv[1]
    inventory = namespace["discover_markdown_resources"]()
    resources = namespace["select_resources_for_request"](prompt, inventory)
    scores = {
        intent: sum(
            config["weight"]
            for keyword in config["keywords"]
            if keyword.lower() in prompt.lower()
        )
        for intent, config in namespace["INTENT_SIGNALS"].items()
    }
    intent = max(scores, key=scores.get) if max(scores.values()) > 0 else None
    print(json.dumps({"intent": intent, "resources": resources}, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(_main())
