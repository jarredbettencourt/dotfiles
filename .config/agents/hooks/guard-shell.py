#!/usr/bin/env python3
"""PreToolUse guardrail for risky shell commands.

Reads Antigravity's camelCase PreToolUse JSON payload from stdin and writes a
strict protojson decision object to stdout. Exits 0 even when denying, because
non-zero exits fail open for user hooks.
"""
import json
import re
import sys

HARD_BLOCK = [
    # rm with recursive + force flags in any order targeting root /
    (
        r"(?:^|[;&|\n]\s*)rm\b(?=[^\n;&|]*\s-(?:[^\s]*r[^\s]*f|[^\s]*f[^\s]*r)\b)[^\n;&|]*\s+/(?:\s|$|[;&|\n])",
        "Blocked destructive rm targeting /",
    ),
    (
        r"(?:^|[;&|\n]\s*)rm\b(?=[^\n;&|]*\s-[^\s]*r\b)(?=[^\n;&|]*\s-[^\s]*f\b)[^\n;&|]*\s+/(?:\s|$|[;&|\n])",
        "Blocked destructive rm targeting /",
    ),
    # git push --force / -f to main/master in any flag order (allows --force-with-lease)
    (
        r"(?:^|[;&|\n]\s*)git\s+push\b(?=[^\n;&|]*\s(?:--force(?!-with-lease)|-f)\b)(?=[^\n;&|]*\b(?:main|master)\b)",
        "Blocked force-push to main/master",
    ),
]

FORCE_ASK = [
    (
        r"(?:^|[;&|\n]\s*)git\s+reset\s+--hard\b",
        "Confirm destructive git reset --hard",
    ),
    (
        r"(?:^|[;&|\n]\s*)git\s+clean\b[^\n;&|]*\s-[^\s]*f",
        "Confirm git clean deleting untracked files",
    ),
    (
        r"\b(?:curl|wget)\b[^\n;&|]*\|\s*(?:ba|z|da)?sh\b",
        "Confirm piping downloaded script directly to shell",
    ),
]


def main() -> None:
    payload = json.load(sys.stdin)
    cmd = payload.get("toolCall", {}).get("args", {}).get("CommandLine", "")

    for pattern, reason in HARD_BLOCK:
        if re.search(pattern, cmd):
            print(json.dumps({"decision": "deny", "reason": reason}))
            return

    for pattern, reason in FORCE_ASK:
        if re.search(pattern, cmd):
            print(json.dumps({"decision": "force_ask", "reason": reason}))
            return

    print(json.dumps({"decision": "allow"}))


if __name__ == "__main__":
    main()
