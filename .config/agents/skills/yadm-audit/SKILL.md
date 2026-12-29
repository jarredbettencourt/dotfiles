---
name: yadm-audit
description: >-
  Audits yadm-managed dotfiles across security, safety, performance, efficiency
  and maintainability, cross-machine portability (macOS and Ubuntu/WSL2), and
  simplicity, including drift checks against the Brewfile and ~/bootstrap.yml.
  Use when the user asks to audit, review, inspect, or optimize their dotfiles
  or yadm setup.
---

# yadm Dotfiles Audit

Perform a structured, read-only audit of `yadm`-managed dotfiles across six
pillars: **Security**, **Safety**, **Performance**, **Efficiency &
Maintainability**, **Portability**, and **Simplicity**.

## Scope & Mode

- **Default:** Run a full 6-pillar audit.
- **Scoped:** If the user names specific pillars (e.g., "performance and
  simplicity"), run the collector and apply only those sections of the rubric.
- **Strictly read-only during audit:** Do not modify, stage, commit, or push
  files during Steps 1–3.

## Step 1: Collect a Read-Only Snapshot

Run the portable collector script:

```sh
~/.config/agents/skills/yadm-audit/scripts/collect.sh
```

Useful flags:

- `--no-timing` — skip `zsh -i -c exit` startup timing runs.
- `--zprof` — include a `zsh/zprof` profile snapshot (use when investigating
  slow startup).
- `--help` — show usage.

> **Sandbox note:** `yadm` and dotfile probes read `$HOME` and
> `~/.local/share/yadm/repo.git`. When running from a workspace outside `$HOME`,
> the sandbox may hide those paths; re-run `collect.sh` outside the sandbox
> (with user approval) or start the session from `$HOME` so the collector can
> inspect the real repo.

## Step 2: Semantic Audit

1. Read [references/rubric.md](./references/rubric.md) for the detailed
   checklist and severity calibration for the requested pillars.
2. Inspect relevant tracked files reported by `yadm list` (for example:
   `~/.zshenv`, `~/.zprofile`, `~/.zshrc`, `~/.config/zsh/*`, `~/.gitconfig`,
   `~/.config/git/*`, `~/.ssh/config`, `~/bootstrap.yml`, `~/.config/yadm/*`,
   and any `##os.*`, `##class.*`, or `##template` files).
3. **Never read private key contents or decrypted secret values.** Only inspect
   metadata, permissions, filenames, and non-secret config.
4. Correlate static code review with the collector's runtime probes (`zsh`
   startup timing, syntax checks, broken symlinks, package and tool
   availability, and git SSH signing state).

## Step 3: Present the Audit Report

Structure the report concisely:

1. **Snapshot Summary** — OS/WSL2 environment, `yadm` sync state, tracked file
   count, and median `zsh` startup time (if measured).
2. **Executive Summary** — overall health plus the **top 3 highest-leverage
   improvements**.
3. **Findings by Pillar** — grouped under `Security`, `Safety`, `Performance`,
   `Efficiency & Maintainability`, `Portability`, and `Simplicity`. Give each
   finding:
   - Short ID (`SEC-1`, `SAFE-1`, `PERF-1`, `MAINT-1`, `PORT-1`, `SIMP-1`)
   - Severity (`Critical`, `High`, `Medium`, `Low`)
   - File/line link (`file:///...`)
   - Concrete impact
   - Minimal recommended fix
   Omit empty pillars or note "No issues found."

## Step 4: Optional Guided Remediation (Opt-In)

After delivering the report, ask whether the user wants to apply any findings
(by ID, severity, or pillar).

- Make **no edits** until the user approves specific items.
- For approved items:
  - Apply minimal, idiomatic changes matching existing conventions.
  - Never bypass git signing or hooks, and never commit secrets.
  - Verify changes with targeted checks (`zsh -n`, `sh -n`, re-running
    `collect.sh` or startup timing probes, and `yadm diff`).
  - Leave `yadm add`, `yadm commit`, and `yadm push` to the user unless they
    explicitly ask you to run them.
