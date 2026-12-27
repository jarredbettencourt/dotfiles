# Obsidian Vault Audit Rubric

Detailed checklist and severity calibration for the `obsidian-audit` skill.

## Vault Vision & Design Principles

Use these principles as the yardstick — avoid recommending heavy PKM ceremony
that adds friction and discourages daily use:

1. **Life OS + Reference Hub:** The vault should make it effortless to capture
   thoughts today and find trusted personal/career reference notes later.
2. **Clean Topic Folders + Light Linking:** Keep a small, stable set of
   life-area folders (`Career`, `Daily`, `Finance & Legal`, `Health & Food`,
   `Ideas & Reading`, `Life & Errands`, `Planning`, `Tech & Homelab`,
   `Templates`). Don't penalize low graph density by itself — only flag missing
   links when facts are hard to find or duplicated across notes.
3. **Daily Notes Are a Capture Stream, Not Storage:** Daily notes should stay
   short and low-friction. Durable facts (maintenance logs, financial decisions,
   research conclusions) should be promoted to their topic folder. Unfinished
   tasks should not be copy-pasted across days.
4. **One Clear Home for Tasks:** Avoid scattering open tasks across multiple
   overlapping planning notes and old daily notes.
5. **Minimal Metadata & Plugin Overhead:** Prefer consistent, lightweight tags
   and minimal YAML frontmatter (e.g., `tags`) over complex property schemas or
   plugin sprawl.

---

## Severity Calibration

| Severity | Criteria |
| --- | --- |
| **Critical** | Active sync conflict / corruption risk, plaintext secrets/credentials exposed in synced notes, or imminent data-loss risk. |
| **High** | Unsafe destructive defaults (`promptDelete: false`), broken sync/encryption settings, or severe task/folder friction blocking daily use. |
| **Medium** | Rolled-over duplicate tasks, fragmented planning notes, evergreen facts trapped in Daily notes, inconsistent template/tag conventions, or broken internal links. |
| **Low** | Leftover plugin metadata (`types.json`), minor stub notes, cosmetic naming quirks (`$` prefixes), or optional MOC/index improvements. |

---

## 1. Safety & Sync (`SYNC-*`)

- **Conflicting sync engines:** Verify core Obsidian Sync (`core-plugins.json`
  `"sync"`) is not enabled alongside a community sync plugin (e.g.,
  `obsidian-livesync`) or cloud-sync folder (OneDrive/Dropbox/iCloud) that could
  cause conflicts or duplication.
- **Encryption & credentials:** For `obsidian-livesync`, verify `encrypt: true`,
  `acceptUnencryptedContent: false`, `permitEmptyPassphrase: false`, and that
  credentials/passphrase are encrypted at rest (never print credential values).
- **In-vault recovery nets:** An independent backup is maintained outside the
  vault, so do **not** flag the absence of `.git` or an in-vault backup tool.
  Only verify Obsidian's built-in recovery nets (`file-recovery`, LiveSync
  `useHistory`, and `trashInsteadDelete`).
- **Safe defaults:** Check `app.json` for `promptDelete: false`, missing/broken
  attachment folder config, or risky plugin settings.
- **Plugin hygiene:** Check installed vs. enabled community plugins, unused
  plugins, and leftover schema keys in `types.json` (e.g., `TQ_*` from an
  uninstalled Tasks plugin).

## 2. Structure & Vision (`ORG-*`)

- **Folder clarity & overlap:** Flag folders with unclear boundaries, duplicate
  purposes, empty directories, or stray root files that belong in a life area.
- **Planning & task fragmentation:** Check `Planning/` (and similar folders) for
  overlapping task lists, unfilled templates masquerading as active notes, or
  plain-bullet lists duplicating checkbox lists.
- **Evergreen facts trapped in Daily notes:** Scan recent and notable Daily
  notes for durable reference information (e.g., car maintenance, medical/legal
  notes, financial account details, book/tech research) that should live in a
  topic folder.
- **Stub & placeholder bloat:** Flag notes under ~20 words or blank template
  instantiations that add clutter without value; recommend merging, expanding,
  or deleting.

## 3. Daily & Tasks (`TASK-*`)

- **Task rollover bloat:** Flag identical or near-identical open tasks (`- [ ]`)
  copy-pasted across multiple Daily notes.
- **Stale open tasks:** Highlight old Daily notes (>30 days) with lingering open
  tasks that should be completed, dropped, or moved to a single active task
  list.
- **Daily Note template alignment:** Compare `Templates/Daily Note Template.md`
  and `daily-notes.json` against actual Daily notes to verify low friction and
  consistent structure.

## 4. Links & Metadata (`META-*`)

- **Broken internal links:** Flag unresolved `[[wikilinks]]` and local Markdown
  links (ignore external URLs, `mailto:`, `tel:`, `obsidian://`, and same-note
  heading anchors).
- **Ambiguous filenames:** Flag duplicate note basenames across folders (which
  make shorthand `[[wikilinks]]` ambiguous).
- **High-value linking opportunities:** Don't flag orphans purely for being
  unlinked. Instead, highlight specific places where a link or lightweight index
  note (e.g., `Career/LeetCode` hub, or linking Daily logs to topic notes) would
  noticeably improve navigation.
- **Frontmatter & tag consistency:** Check for YAML syntax errors, tag case
  collisions, and inconsistent tagging within the same folder (e.g., mixed YAML
  vs. inline `#daily`, or a single untagged note in a uniformly tagged folder).

## 5. Hygiene & Privacy (`HYG-*`)

- **Sensitive data check:** Flag notes matching patterns for private keys, API
  tokens, SSNs, or plaintext `password:`/`pin:` fields. Report **only** the file
  path and category — never echo sensitive values.
- **Attachments & bloat:** Flag unreferenced attachments, large files (>1 MB),
  and accumulated `.trash/` contents.
- **Naming & portability:** Flag untitled notes (`Untitled.md`), stray special
  characters in filenames (like leading `$` or trailing spaces) that complicate
  cross-platform sync or CLI tools.

---

## Weekly Review Checklist (`--weekly`)

Keep weekly reviews fast (5 minutes) and action-oriented:

1. **Scan recent Daily notes** (last 14 days): pull out any durable facts into
   their topic folder (`Car.md`, `Credit Cards.md`, `Homelab.md`, etc.).
2. **Triage open tasks**: mark completed items done, delete dead tasks, and
   consolidate anything still active into one canonical list.
3. **Clear friction**: delete blank Daily notes created on open, fix any broken
   links, and either flesh out or merge tiny stubs.
4. **Spot one structural tweak**: note a single small improvement (template
   tweak, folder cleanup, or link) so the vault gets slightly better every week.
