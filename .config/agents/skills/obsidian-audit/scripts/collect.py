#!/usr/bin/env python3
"""Read-only Obsidian vault collector for the obsidian-audit skill.

Stdlib-only, portable across macOS, Linux, and WSL2. Never prints secret values
or sync credentials.
"""
import argparse
import datetime as dt
import json
import os
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path
from urllib.parse import unquote


def win_to_wsl_path(raw: str) -> Path:
    m = re.match(r"^([A-Za-z]):[\\/](.*)$", raw)
    if m and Path("/mnt").exists():
        drive = m.group(1).lower()
        rest = m.group(2).replace("\\", "/")
        return Path(f"/mnt/{drive}/{rest}")
    return Path(raw)


def discover_vault() -> Path | None:
    candidates: list[Path] = [
        Path.home() / "Library/Application Support/obsidian/obsidian.json",
        Path.home() / ".config/obsidian/obsidian.json",
    ]
    wsl_users = Path("/mnt/c/Users")
    if wsl_users.exists():
        try:
            for u in sorted(wsl_users.iterdir()):
                cfg = u / "AppData/Roaming/obsidian/obsidian.json"
                if cfg.is_file():
                    candidates.append(cfg)
        except OSError:
            pass

    for cfg in candidates:
        if not cfg.is_file():
            continue
        try:
            data = json.loads(cfg.read_text(encoding="utf-8", errors="replace"))
        except Exception:
            continue
        vaults = data.get("vaults", {})
        if not isinstance(vaults, dict):
            continue
        # Prefer currently open vault, else most recent ts
        ordered = sorted(
            vaults.values(),
            key=lambda v: (bool(v.get("open")), v.get("ts", 0)),
            reverse=True,
        )
        for v in ordered:
            p_raw = v.get("path")
            if not p_raw:
                continue
            p = win_to_wsl_path(p_raw)
            if p.is_dir():
                return p
    return None


def load_json_safe(p: Path):
    try:
        return json.loads(p.read_text(encoding="utf-8", errors="replace"))
    except Exception as e:
        return {"_error": str(e)}


def strip_code(text: str) -> str:
    text = re.sub(r"```.*?```", "", text, flags=re.S)
    text = re.sub(r"`[^`\n]+`", "", text)
    return text


def parse_frontmatter(text: str):
    if not text.startswith("---\n") and not text.startswith("---\r\n"):
        return None, text, None
    m = re.match(r"^---\r?\n(.*?)\r?\n---(?:\r?\n|$)", text, flags=re.S)
    if not m:
        return None, text, "unclosed_frontmatter"
    raw = m.group(1)
    body = text[m.end():]
    data: dict = {}
    current_key = None
    for line in raw.splitlines():
        if not line.strip() or line.strip().startswith("#"):
            continue
        km = re.match(r"^([A-Za-z0-9_\-\s]+?):\s*(.*)$", line)
        if km and not line.startswith((" ", "\t", "-")):
            k = km.group(1).strip()
            v = km.group(2).strip()
            current_key = k
            if v == "":
                data[k] = []
            elif v.startswith("[") and v.endswith("]"):
                data[k] = [x.strip().strip("'\"") for x in v[1:-1].split(",") if x.strip()]
            else:
                data[k] = v.strip("'\"")
        elif current_key and line.strip().startswith("- "):
            if not isinstance(data.get(current_key), list):
                data[current_key] = []
            data[current_key].append(line.strip()[2:].strip().strip("'\""))
    return data, body, None


def summarize_livesync(obs_dir: Path) -> dict | None:
    p = obs_dir / "plugins/obsidian-livesync/data.json"
    if not p.is_file():
        return None
    d = load_json_safe(p)
    if "_error" in d:
        return d
    manifest = load_json_safe(obs_dir / "plugins/obsidian-livesync/manifest.json")
    return {
        "version": manifest.get("version") if isinstance(manifest, dict) else None,
        "isConfigured": bool(d.get("isConfigured")),
        "liveSync": bool(d.get("liveSync")),
        "encrypt": bool(d.get("encrypt")),
        "E2EEAlgorithm": d.get("E2EEAlgorithm"),
        "usePathObfuscation": bool(d.get("usePathObfuscation")),
        "encryptInternalMetadata": bool(d.get("encryptInternalMetadata")),
        "acceptUnencryptedContent": bool(d.get("acceptUnencryptedContent")),
        "permitEmptyPassphrase": bool(d.get("permitEmptyPassphrase")),
        "trashInsteadDelete": bool(d.get("trashInsteadDelete")),
        "useHistory": bool(d.get("useHistory")),
        "hasPlaintextPassword": bool(d.get("couchDB_PASSWORD")),
        "hasPlaintextPassphrase": bool(d.get("passphrase")),
        "hasEncryptedCredentials": bool(d.get("encryptedCouchDBConnection") or d.get("encryptedPassphrase")),
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Read-only Obsidian vault audit collector.")
    parser.add_argument("--vault", help="Path to the Obsidian vault (auto-discovered if omitted).")
    parser.add_argument("--weekly", action="store_true", help="Produce a compact weekly review snapshot.")
    parser.add_argument("--days", type=int, default=14, help="Lookback window in days for --weekly (default: 14).")
    args = parser.parse_args()

    vault = Path(args.vault).expanduser() if args.vault else discover_vault()
    if not vault or not vault.is_dir():
        print(json.dumps({
            "error": "Vault not found. Pass --vault <path> or run outside the sandbox if the vault is outside the workspace.",
            "checked_path": str(vault) if vault else None,
        }, indent=2))
        return 1

    now = dt.datetime.now(dt.timezone.utc)
    cutoff = now - dt.timedelta(days=args.days)

    obs_dir = vault / ".obsidian"
    obs_cfg: dict = {}
    if obs_dir.is_dir():
        for fname in [
            "app.json",
            "core-plugins.json",
            "community-plugins.json",
            "daily-notes.json",
            "templates.json",
            "types.json",
        ]:
            fp = obs_dir / fname
            if fp.is_file():
                obs_cfg[fname] = load_json_safe(fp)
        plugins_dir = obs_dir / "plugins"
        if plugins_dir.is_dir():
            obs_cfg["installed_community_plugins"] = sorted(
                [p.name for p in plugins_dir.iterdir() if p.is_dir()]
            )
        ls_summary = summarize_livesync(obs_dir)
        if ls_summary is not None:
            obs_cfg["livesync_summary"] = ls_summary

    # Walk vault
    all_files: list[Path] = []
    md_files: list[Path] = []
    attachment_files: list[Path] = []
    empty_dirs: list[str] = []
    trash_files = 0
    trash_bytes = 0
    large_files = []
    by_ext = Counter()
    by_top = defaultdict(lambda: {"files": 0, "md": 0, "bytes": 0})
    total_bytes = 0
    recently_modified = []

    for root, dirs, files in os.walk(vault):
        root_p = Path(root)
        rel_root = root_p.relative_to(vault)
        parts = rel_root.parts

        if parts and parts[0] in (".obsidian", ".git"):
            dirs[:] = []
            continue

        if parts and parts[0] == ".trash":
            for f in files:
                trash_files += 1
                try:
                    trash_bytes += (root_p / f).stat().st_size
                except OSError:
                    pass
            continue

        if not dirs and not files and rel_root != Path("."):
            empty_dirs.append(rel_root.as_posix())

        for f in files:
            fp = root_p / f
            rel = fp.relative_to(vault)
            ext = fp.suffix.lower() or "(no ext)"
            try:
                st = fp.stat()
                sz = st.st_size
                mtime = dt.datetime.fromtimestamp(st.st_mtime, tz=dt.timezone.utc)
            except OSError:
                sz = 0
                mtime = None

            total_bytes += sz
            by_ext[ext] += 1
            top = rel.parts[0] if len(rel.parts) > 1 else "(root)"
            by_top[top]["files"] += 1
            by_top[top]["bytes"] += sz
            if ext == ".md":
                by_top[top]["md"] += 1
                md_files.append(fp)
            else:
                attachment_files.append(fp)

            if sz > 1_000_000:
                large_files.append({"path": rel.as_posix(), "bytes": sz})
            if mtime and mtime >= cutoff:
                recently_modified.append({
                    "path": rel.as_posix(),
                    "mtime": mtime.strftime("%Y-%m-%d"),
                    "bytes": sz,
                })
            all_files.append(fp)

    # Index for link resolution
    rel_paths_lower = set()
    rel_no_ext_lower = set()
    stem_to_paths: dict[str, list[str]] = defaultdict(list)
    name_to_paths: dict[str, list[str]] = defaultdict(list)
    lower_to_canon = {}

    for fp in all_files:
        rel_str = fp.relative_to(vault).as_posix()
        rel_l = rel_str.lower()
        lower_to_canon[rel_l] = rel_str
        rel_paths_lower.add(rel_l)
        if fp.suffix.lower() == ".md":
            rel_no_ext_lower.add(rel_l[:-3])
            stem_to_paths[fp.stem.lower()].append(rel_str)
        name_to_paths[fp.name.lower()].append(rel_str)

    # Read notes & extract aliases
    note_texts: dict[str, str] = {}
    aliases_map: dict[str, list[str]] = defaultdict(list)
    fm_errors = []

    for fp in md_files:
        rel_str = fp.relative_to(vault).as_posix()
        try:
            text = fp.read_text(encoding="utf-8", errors="replace")
        except Exception as e:
            fm_errors.append({"path": rel_str, "error": f"read_error:{e}"})
            continue
        note_texts[rel_str] = text
        fm, _, _ = parse_frontmatter(text)
        if isinstance(fm, dict):
            al = fm.get("aliases") or fm.get("alias")
            if isinstance(al, str) and al.strip():
                aliases_map[al.strip().lower()].append(rel_str)
            elif isinstance(al, list):
                for a in al:
                    if isinstance(a, str) and a.strip():
                        aliases_map[a.strip().lower()].append(rel_str)

    def resolve_target(raw_target: str):
        target = raw_target.split("#", 1)[0].strip()
        if not target:
            return ("self", None)
        t_norm = target.replace("\\", "/").lstrip("/")
        tl = t_norm.lower()
        if tl in rel_paths_lower:
            return ("file", tl)
        if tl in rel_no_ext_lower:
            return ("note", tl + ".md")
        if tl.endswith(".md") and tl[:-3] in rel_no_ext_lower:
            return ("note", tl)
        if tl in stem_to_paths:
            return ("note", stem_to_paths[tl][0].lower())
        if tl in name_to_paths:
            p = name_to_paths[tl][0].lower()
            return ("note" if p.endswith(".md") else "file", p)
        if tl in aliases_map:
            return ("note", aliases_map[tl][0].lower())
        return ("broken", target)

    secret_patterns = [
        ("private_key_header", re.compile(r"-----BEGIN (?:RSA |OPENSSH |EC |PGP )?PRIVATE KEY-----")),
        ("aws_key", re.compile(r"\bAKIA[0-9A-Z]{16}\b")),
        ("github_token", re.compile(r"\b(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{36}\b")),
        ("api_secret_key", re.compile(r"\b(?:sk-[A-Za-z0-9]{20,}|sk_live_[A-Za-z0-9]{20,})\b")),
        ("ssn_pattern", re.compile(r"\b\d{3}-\d{2}-\d{4}\b")),
        ("credential_field", re.compile(r"(?i)\b(?:password|passwd|passphrase|pin|cvv)\s*[:=]\s*\S+")),
    ]

    daily_folder = (obs_cfg.get("daily-notes.json") or {}).get("folder", "Daily").strip("/")

    word_counts = []
    empty_notes = []
    stub_notes = []
    untitled_notes = []
    special_char_names = []
    fm_present = 0
    fm_keys = Counter()
    tags_counter = Counter()
    tag_cases = defaultdict(set)
    daily_tag_styles = Counter()
    recent_daily_notes = []

    open_tasks_by_note = []
    task_text_locations: dict[str, list[str]] = defaultdict(list)
    total_open_tasks = 0
    total_done_tasks = 0

    out_links: dict[str, set[str]] = defaultdict(set)
    in_links: dict[str, set[str]] = defaultdict(set)
    broken_links = []
    referenced_attachments: set[str] = set()
    sensitive_flags: dict[str, set[str]] = defaultdict(set)

    for rel_str, text in sorted(note_texts.items()):
        fm, body, err = parse_frontmatter(text)
        if err:
            fm_errors.append({"path": rel_str, "error": err})

        has_yaml_daily = False
        if fm is not None:
            fm_present += 1
            for k in fm.keys():
                fm_keys[str(k)] += 1
            ftags = fm.get("tags") or fm.get("tag")
            extracted = []
            if isinstance(ftags, str):
                extracted = [t.strip().lstrip("#") for t in re.split(r"[,\s]+", ftags) if t.strip()]
            elif isinstance(ftags, list):
                extracted = [t.strip().lstrip("#") for t in ftags if isinstance(t, str) and t.strip()]
            for t in extracted:
                tags_counter[t] += 1
                tag_cases[t.lower()].add(t)
                if t.lower() == "daily":
                    has_yaml_daily = True

        clean_body = strip_code(body)
        words = re.findall(r"\b\w+\b", clean_body)
        wc = len(words)
        word_counts.append((wc, rel_str))
        if wc == 0:
            empty_notes.append(rel_str)
        elif wc < 20:
            stub_notes.append({"path": rel_str, "words": wc})

        stem = Path(rel_str).stem
        if re.match(r"(?i)^untitled", stem):
            untitled_notes.append(rel_str)
        if re.search(r"^\$|[\?<>:\*\|]", Path(rel_str).name):
            special_char_names.append(rel_str)

        has_inline_daily = False
        for tm in re.finditer(r"(?<![\w/])#([A-Za-z][A-Za-z0-9_/\-]*)", clean_body):
            tag = tm.group(1)
            tags_counter[tag] += 1
            tag_cases[tag.lower()].add(tag)
            if tag.lower() == "daily":
                has_inline_daily = True

        if daily_folder and rel_str.startswith(daily_folder + "/"):
            if has_yaml_daily:
                daily_tag_styles["yaml_daily"] += 1
            elif has_inline_daily:
                daily_tag_styles["inline_daily"] += 1
            else:
                daily_tag_styles["untagged"] += 1
            # Check date in filename YYYY-MM-DD
            dm = re.match(r"^(\d{4}-\d{2}-\d{2})$", stem)
            if dm:
                try:
                    d_obj = dt.datetime.strptime(dm.group(1), "%Y-%m-%d").replace(tzinfo=dt.timezone.utc)
                    if d_obj >= cutoff:
                        recent_daily_notes.append({"path": rel_str, "words": wc})
                except ValueError:
                    pass

        # Tasks
        open_matches = re.findall(r"(?m)^\s*[-*]\s+\[ \]\s*(.*)$", clean_body)
        done_matches = re.findall(r"(?m)^\s*[-*]\s+\[[xX]\]\s*(.*)$", clean_body)
        open_t = len(open_matches)
        done_t = len(done_matches)
        total_open_tasks += open_t
        total_done_tasks += done_t
        if open_t > 0:
            open_tasks_by_note.append({"path": rel_str, "open": open_t, "done": done_t})
            for task_line in open_matches:
                norm = re.sub(r"\s+", " ", task_line.strip().lower())
                if len(norm) >= 8:
                    task_text_locations[norm].append(rel_str)

        # Wikilinks & embeds
        for wm in re.finditer(r"!?\[\[([^\[\]\n]+?)\]\]", clean_body):
            target_part = wm.group(1).split("|", 1)[0].strip()
            kind, resolved = resolve_target(target_part)
            if kind == "note":
                canon = lower_to_canon.get(resolved, resolved)
                if canon != rel_str:
                    out_links[rel_str].add(canon)
                    in_links[canon].add(rel_str)
            elif kind == "file":
                referenced_attachments.add(lower_to_canon.get(resolved, resolved))
            elif kind == "broken":
                broken_links.append({"source": rel_str, "target": target_part, "syntax": "wikilink"})

        # Local Markdown links
        for mm in re.finditer(r"!?\[[^\]]*\]\(([^)\n]+)\)", clean_body):
            url = mm.group(1).strip().strip("<>")
            if re.match(r"^(?:https?://|mailto:|tel:|sms:|obsidian://|file://|#)", url, re.I):
                continue
            url_dec = unquote(url)
            kind, resolved = resolve_target(url_dec)
            if kind == "broken":
                rel_candidate = (Path(rel_str).parent / url_dec).as_posix()
                kind, resolved = resolve_target(rel_candidate)
            if kind == "note":
                canon = lower_to_canon.get(resolved, resolved)
                if canon != rel_str:
                    out_links[rel_str].add(canon)
                    in_links[canon].add(rel_str)
            elif kind == "file":
                referenced_attachments.add(lower_to_canon.get(resolved, resolved))
            elif kind == "broken":
                broken_links.append({"source": rel_str, "target": url_dec, "syntax": "markdown"})

        for cat, pat in secret_patterns:
            if pat.search(text):
                sensitive_flags[rel_str].add(cat)

    duplicate_tasks = [
        {"task_preview": k[:90], "count": len(v), "notes": sorted(set(v))}
        for k, v in sorted(task_text_locations.items(), key=lambda kv: -len(kv[1]))
        if len(set(v)) > 1
    ]

    all_note_rels = sorted(note_texts.keys())
    orphans = [n for n in all_note_rels if not in_links[n] and not out_links[n]]
    dup_stems = {k: v for k, v in stem_to_paths.items() if len(v) > 1}
    unreferenced_attachments = sorted([
        fp.relative_to(vault).as_posix()
        for fp in attachment_files
        if fp.relative_to(vault).as_posix() not in referenced_attachments
    ])

    # Detect leftover TQ_* keys in types.json if obsidian-tasks-plugin not installed
    installed_plugins = set(obs_cfg.get("installed_community_plugins", []))
    types_keys = list(((obs_cfg.get("types.json") or {}).get("types") or {}).keys())
    leftover_tq_keys = (
        [k for k in types_keys if k.startswith("TQ_")]
        if "obsidian-tasks-plugin" not in installed_plugins
        else []
    )

    if args.weekly:
        output = {
            "mode": "weekly",
            "vault_path": str(vault),
            "lookback_days": args.days,
            "recent_daily_notes": sorted(recent_daily_notes, key=lambda x: x["path"]),
            "recently_modified_files": sorted(recently_modified, key=lambda x: x["mtime"], reverse=True),
            "tasks": {
                "total_open": total_open_tasks,
                "total_done": total_done_tasks,
                "notes_with_open_tasks": sorted(open_tasks_by_note, key=lambda x: -x["open"]),
                "duplicate_open_tasks": duplicate_tasks[:25],
            },
            "stub_notes_lt_20w": stub_notes,
            "broken_links": broken_links,
        }
        print(json.dumps(output, indent=2))
        return 0

    output = {
        "mode": "full",
        "vault_path": str(vault),
        "sync_and_safety": {
            "has_git": (vault / ".git").exists(),
            "has_stfolder": (vault / ".stfolder").exists(),
            "has_obsidian_sync_config": (obs_dir / "sync.json").exists(),
            "core_sync_enabled": bool((obs_cfg.get("core-plugins.json") or {}).get("sync")),
            "file_recovery_enabled": bool((obs_cfg.get("core-plugins.json") or {}).get("file-recovery")),
            "prompt_delete": (obs_cfg.get("app.json") or {}).get("promptDelete", True),
            "open_behavior": (obs_cfg.get("app.json") or {}).get("openBehavior"),
            "attachment_folder_path": (obs_cfg.get("app.json") or {}).get("attachmentFolderPath"),
            "daily_notes_config": obs_cfg.get("daily-notes.json"),
            "templates_config": obs_cfg.get("templates.json"),
            "enabled_community_plugins": obs_cfg.get("community-plugins.json", []),
            "installed_community_plugins": sorted(installed_plugins),
            "livesync_summary": obs_cfg.get("livesync_summary"),
            "leftover_tq_type_keys_count": len(leftover_tq_keys),
        },
        "inventory": {
            "total_files": len(all_files),
            "total_md": len(all_note_rels),
            "total_words": sum(w for w, _ in word_counts),
            "avg_words": round(sum(w for w, _ in word_counts) / max(len(word_counts), 1), 1),
            "total_size_bytes": total_bytes,
            "by_extension": dict(by_ext.most_common()),
            "by_top_folder": {k: v for k, v in sorted(by_top.items())},
            "empty_dirs": empty_dirs,
            "trash_files": trash_files,
            "trash_bytes": trash_bytes,
            "large_files_gt_1mb": large_files,
        },
        "notes": {
            "empty_notes": empty_notes,
            "stub_notes_lt_20w": stub_notes,
            "untitled_notes": untitled_notes,
            "special_char_names": special_char_names,
            "duplicate_stems": dup_stems,
            "daily_tag_styles": dict(daily_tag_styles),
            "recent_daily_notes": sorted(recent_daily_notes, key=lambda x: x["path"]),
        },
        "links": {
            "total_internal_edges": sum(len(v) for v in out_links.values()),
            "orphan_count": len(orphans),
            "broken_links_count": len(broken_links),
            "broken_links": broken_links[:50],
            "top_hubs_by_inlinks": sorted(
                [(len(in_links[n]), n) for n in all_note_rels if in_links[n]],
                reverse=True,
            )[:10],
            "unreferenced_attachments": unreferenced_attachments,
        },
        "metadata": {
            "frontmatter_present": fm_present,
            "frontmatter_missing_count": len(all_note_rels) - fm_present,
            "frontmatter_errors": fm_errors,
            "frontmatter_keys": dict(fm_keys.most_common()),
            "unique_tags": len(tags_counter),
            "top_tags": dict(tags_counter.most_common(25)),
            "tag_case_collisions": {k: sorted(v) for k, v in tag_cases.items() if len(v) > 1},
        },
        "tasks": {
            "total_open": total_open_tasks,
            "total_done": total_done_tasks,
            "notes_with_open_tasks": sorted(open_tasks_by_note, key=lambda x: -x["open"]),
            "duplicate_open_tasks": duplicate_tasks[:25],
        },
        "privacy": {
            "sensitive_data_flags": {k: sorted(v) for k, v in sorted(sensitive_flags.items())},
        },
    }
    print(json.dumps(output, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
