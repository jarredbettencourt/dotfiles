---
name: obsidian-audit
description: >-
  Audits an Obsidian vault across safety and sync, folder structure and vault
  vision, daily notes and tasks, links and metadata, and content hygiene, with
  both a full vault audit and a fast weekly review mode. Use when the user asks
  to audit, review, declutter, organize, or run a weekly review of their
  Obsidian vault or notes.
---

# Obsidian Vault Audit

Perform a structured, read-only audit (or weekly review) of an Obsidian vault
against its **Vault Vision** and five pillars: **Safety & Sync**, **Structure &
Vision**, **Daily & Tasks**, **Links & Metadata**, and **Hygiene & Privacy**.

## Vault Vision (North Star)

Audit against this target operating model (refine in
[references/rubric.md](./references/rubric.md) as preferences evolve):

- **Role:** Life OS + personal/career reference hub.
- **Structure:** Clean life-area topic folders + light linking (no forced graph
  complexity or heavy frontmatter).
- **Daily notes:** Lightweight daily capture and log — not a permanent graveyard
  for rolled-over tasks or evergreen facts.
- **Evergreen notes:** Single source of truth per topic; durable facts from
  Daily notes get promoted into (or linked from) their home folder.
- **Setup:** Minimal plugins, reliable encrypted sync, and safe defaults.

## Scope & Mode

- **Full Audit (default):** Run all 5 pillars.
- **Weekly Review (`weekly`):** When the user asks for a weekly review, triage,
  or declutter, run the collector with `--weekly` and focus on recent Daily
  notes, open/duplicated tasks, evergreen facts to promote, and new stubs.
- **Scoped:** If the user names specific pillars (e.g., "tasks and structure"),
  apply only those sections of the rubric.
- **Strictly read-only during audit:** Do not edit, move, or delete vault files
  during Steps 1–3.

## Step 1: Collect a Read-Only Snapshot

Run the portable collector script:

```sh
~/.config/agents/skills/obsidian-audit/scripts/collect.py
```

Useful flags:

- `--vault <path>` — explicitly set the vault path (otherwise auto-discovered
  from Obsidian's `obsidian.json` across macOS, Linux, and WSL2).
- `--weekly` — compact snapshot focused on recent Daily notes, open/duplicate
  tasks, and recently modified files.
- `--days <N>` — lookback window for `--weekly` (default: `14`).
- `--help` — show usage.

> **Sandbox note:** On WSL2 or outside the vault workspace, the sandbox may hide
> `/mnt/c/Users/...` or `$HOME`. If `collect.py` reports the vault is not found,
> re-run it outside the sandbox (with user approval) or start the session in the
> vault directory.

## Step 2: Semantic Audit

1. Read [references/rubric.md](./references/rubric.md) for the detailed
   checklist, Vault Vision rules, and severity calibration.
2. Inspect relevant files surfaced by the collector:
   - `.obsidian/` configs (`app.json`, `core-plugins.json`,
     `community-plugins.json`, `daily-notes.json`, `templates.json`,
     `types.json`) and sync plugin status.
   - Recent or task-heavy `Daily/` notes, `Planning/` notes, `Templates/`, and
     stub notes.
3. **Never print secret values, passphrases, or encrypted/plaintext sync
   credentials.** Report only the file path and issue category.
4. Correlate collector metrics with actual note contents — especially looking
   for evergreen facts trapped in Daily notes, duplicated tasks across folders,
   and notes that belong in another life area.

## Step 3: Present the Report

### Full Audit Format

1. **Snapshot Summary** — vault path, note/word counts, folder distribution,
   sync/backup posture, and open vs. completed task counts.
2. **Executive Summary** — overall vault health plus the **top 3
   highest-leverage improvements** to reduce friction and increase daily use.
3. **Findings by Pillar** — grouped under `Safety & Sync`, `Structure & Vision`,
   `Daily & Tasks`, `Links & Metadata`, and `Hygiene & Privacy`. Give each
   finding:
   - Short ID (`SYNC-1`, `ORG-1`, `TASK-1`, `META-1`, `HYG-1`)
   - Severity (`Critical`, `High`, `Medium`, `Low`)
   - Clickable file link (`file:///...`)
   - Concrete impact
   - Minimal recommended fix
   Omit empty pillars or note "No issues found."

### Weekly Review Format

1. **This Period's Activity** — Daily notes created, notes modified in the last
   `N` days, and open task delta.
2. **Promote to Evergreen** — specific facts/decisions in recent Daily notes
   that belong in a topic folder (with exact source → destination links).
3. **Task Triage** — duplicated/rolled-over tasks to close, drop, or move to
   `Planning/`.
4. **Quick Declutter** — blank/stub notes or broken links created recently.
5. **Next Week's Focus** — 1–3 tiny habits or fixes to keep the vault effortless.

## Step 4: Optional Guided Remediation (Opt-In)

After delivering the report, ask whether the user wants to apply any items (by
ID, severity, pillar, or section).

- Make **no edits** until the user approves specific items.
- For approved items:
  - Preserve existing writing style and minimal-friction conventions.
  - When moving facts out of a Daily note, leave a short `[[wikilink]]` or
    one-line pointer if chronological context matters.
  - Validate JSON after any `.obsidian/` edit, and remind the user to reload or
    restart Obsidian if it is open so in-memory settings don't overwrite disk
    changes.
  - Re-run `collect.py` after structural/config changes to verify the fix.
