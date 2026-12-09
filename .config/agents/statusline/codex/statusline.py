#!/usr/bin/env python3
"""A portable Codex statusline provider using newline-delimited MCP over stdio."""

import json
import math
import os
from pathlib import Path
import subprocess
import sys


URI = "ui://agents-statusline/footer"
TOOL = {
    "name": "statusline",
    "title": "Workspace and usage",
    "description": "Show the workspace, model, context, cost, and remaining quota.",
    "inputSchema": {"type": "object", "properties": {}},
    "_meta": {
        "openai/ui": {"entrypoints": [{"type": "statusline", "resourceUri": URI}]}
    },
}


def _number(value):
    return (
        isinstance(value, (int, float))
        and not isinstance(value, bool)
        and math.isfinite(value)
    )


def _percent(value):
    return f"{value:.0f}%" if float(value).is_integer() else f"{value:.1f}%"


def _display_path(cwd):
    if not isinstance(cwd, str) or not cwd:
        return None
    home = str(Path.home())
    if cwd == home:
        return "~"
    if cwd.startswith(home + os.sep):
        return "~" + cwd[len(home) :]
    return cwd


def _git_status(cwd):
    if not isinstance(cwd, str) or not os.path.isdir(cwd):
        return None
    try:
        result = subprocess.run(
            ["git", "status", "--porcelain=v1", "--branch"],
            cwd=cwd,
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            encoding="utf-8",
            errors="replace",
            timeout=1,
            check=False,
        )
    except (OSError, subprocess.SubprocessError):
        return None
    if result.returncode != 0 or not result.stdout.startswith("## "):
        return None

    lines = result.stdout.splitlines()
    header = lines[0][3:]
    if header.startswith("No commits yet on "):
        branch = header[len("No commits yet on ") :]
    elif header.startswith("HEAD (no branch)"):
        try:
            detached = subprocess.run(
                ["git", "rev-parse", "--short", "HEAD"],
                cwd=cwd,
                stdin=subprocess.DEVNULL,
                stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL,
                encoding="utf-8",
                errors="replace",
                timeout=1,
                check=False,
            )
            branch = detached.stdout.strip() if detached.returncode == 0 else "HEAD"
        except (OSError, subprocess.SubprocessError):
            branch = "HEAD"
    else:
        branch = header.split("...", 1)[0].split(" ", 1)[0]
    return branch + ("*" if len(lines) > 1 else "")


def _window_label(limit, window):
    name = limit.get("limit_name")
    if isinstance(name, str) and name.strip():
        return name.strip()
    minutes = window.get("window_minutes")
    if not _number(minutes) or minutes <= 0:
        return "quota"
    if minutes % 10080 == 0:
        return f"{minutes // 10080}w"
    if minutes % 1440 == 0:
        return f"{minutes // 1440}d"
    if minutes % 60 == 0:
        return f"{minutes // 60}h"
    return f"{minutes:g}m"


def _quota_fields(account):
    if not isinstance(account, dict) or not isinstance(account.get("rate_limits"), list):
        return []
    fields = []
    for limit in account["rate_limits"]:
        if not isinstance(limit, dict):
            continue
        for key in ("primary_limit", "secondary_limit"):
            window = limit.get(key)
            if not isinstance(window, dict) or not _number(window.get("used_percent")):
                continue
            remaining = max(0.0, 100.0 - window["used_percent"])
            fields.append(f"{_window_label(limit, window)} {_percent(remaining)} left")
    return fields


def render(state):
    """Return a UI tree containing only fields available in this snapshot."""
    if not isinstance(state, dict):
        return None
    thread = state.get("thread")
    if not isinstance(thread, dict):
        thread = {}
    workspace = thread.get("workspace")
    model = thread.get("model")
    usage = thread.get("usage")
    workspace = workspace if isinstance(workspace, dict) else {}
    model = model if isinstance(model, dict) else {}
    usage = usage if isinstance(usage, dict) else {}

    fields = []
    path = _display_path(workspace.get("cwd"))
    if path:
        fields.append((path, "status-path"))
        branch = _git_status(workspace.get("cwd"))
        if branch:
            fields.append((branch, "status-branch"))

    model_name = model.get("display_name") or model.get("id")
    if isinstance(model_name, str) and model_name:
        fields.append((model_name, "status-model"))

    context = usage.get("context")
    context = context if isinstance(context, dict) else {}
    if _number(context.get("used_percentage")):
        fields.append((f"ctx {_percent(context['used_percentage'])}", "status-usage"))

    cost = usage.get("cost")
    cost = cost if isinstance(cost, dict) else {}
    if _number(cost.get("total_cost_usd")):
        fields.append((f"${cost['total_cost_usd']:.2f}", "status-usage"))
    if _number(cost.get("total_credits")):
        fields.append((f"{cost['total_credits']:g} cr", "status-usage"))

    fields.extend((field, "status-limit") for field in _quota_fields(state.get("account")))
    if not fields:
        return None
    return {
        "type": "row",
        "props": {"gap": 1, "wrap": "wrap"},
        "children": [
            {"type": "text", "props": {"color": color}, "children": [value]}
            for value, color in fields
        ],
    }


def respond(method, params):
    if method == "initialize":
        return {
            "protocolVersion": "2025-06-18",
            "capabilities": {"tools": {}, "resources": {}},
            "serverInfo": {"name": "agents-statusline", "version": "1.0"},
        }
    if method == "ping":
        return {}
    if method == "tools/list":
        return {"tools": [TOOL]}
    if method == "tools/call":
        if params.get("name") != TOOL["name"]:
            raise ValueError("Unknown tool name")
        return {
            "content": [{"type": "text", "text": f"The statusline resource is {URI}."}]
        }
    if method == "resources/list":
        return {
            "resources": [
                {"name": "footer", "uri": URI, "mimeType": "application/json"}
            ]
        }
    if method == "resources/templates/list":
        return {"resourceTemplates": []}
    if method == "resources/read":
        if params.get("uri") != URI:
            raise ValueError("Unknown resource URI")
        state = params.get("_meta", {}).get("com.openai/codex-statusline-state", {})
        return {
            "contents": [
                {
                    "uri": URI,
                    "mimeType": "application/json",
                    "text": json.dumps(render(state), ensure_ascii=False),
                }
            ]
        }
    raise KeyError(method)


def main():
    for line in sys.stdin.buffer:
        reply = {"jsonrpc": "2.0", "id": None}
        try:
            request = json.loads(line)
            if not isinstance(request, dict) or not isinstance(
                request.get("method"), str
            ):
                reply["error"] = {"code": -32600, "message": "Invalid request"}
            elif "id" not in request:
                continue
            else:
                reply["id"] = request["id"]
                reply["result"] = respond(request["method"], request.get("params", {}))
        except json.JSONDecodeError:
            reply["error"] = {"code": -32700, "message": "Parse error"}
        except KeyError:
            reply["error"] = {"code": -32601, "message": "Method not found"}
        except (TypeError, ValueError, AttributeError):
            reply["error"] = {"code": -32602, "message": "Invalid parameters"}
        print(json.dumps(reply), flush=True)


if __name__ == "__main__":
    main()
