# Dotfiles Audit Rubric

Detailed checklist for the 6-pillar `yadm-audit` skill. Tailor checks to what
is actually present in the user's tracked files and environment (macOS work
laptop vs. Ubuntu/WSL2 home environment).

## Severity Calibration

| Severity | Criteria |
| --- | --- |
| **Critical** | Active secret exposure, exploitable shell injection/RCE pattern, broken/insecure private key permissions, or data-loss risk. |
| **High** | Likely breakage on the other OS, non-idempotent destructive bootstrap step, major startup bottleneck (`>300ms` attributable), or broken git signing. |
| **Medium** | Real maintainability drift, unguarded OS assumption, moderate perf waste (`150–300ms` total or avoidable subshells), or risky shell footgun. |
| **Low** | Minor simplification, dead/commented-out code, cosmetic inconsistency, or small native-feature replacement. |

---

## 1. Security (`SEC-*`)

- **Tracked secrets & credentials:** Check `yadm list` for `.env`, private SSH
  keys (`id_*` without `.pub`), `.pem`/`.key`, `.netrc`, `.npmrc`, `.pypirc`,
  API tokens, or plaintext credentials. Check whether sensitive files belong in
  `yadm encrypt` or an untracked local override.
- **Permissions:** Verify `~/.ssh` (`700`), `~/.ssh/config` (`600`), `~/.gnupg`
  (`700`), and SSH private keys (`600`) have no group/other read/write/execute
  bits.
- **Risky shell/bootstrap patterns:** Flag `curl | sh` / `wget -O - | sh`
  without checksum/signature verification, `eval` on dynamic or untrusted
  strings, disabled TLS verification (`curl -k`, `NODE_TLS_REJECT_UNAUTHORIZED=0`),
  or disabled SSH host key checks (`StrictHostKeyChecking no` broadly).
- **PATH safety:** Flag `.`, empty segments (`::`), or world-writable
  directories in `PATH`.
- **Git SSH signing:** Verify `gpg.format`, `commit.gpgsign`, and
  `user.signingkey` are consistent and that the referenced key/file exists on
  the current machine (never print private key contents). Flag commits whose
  signer isn't in `~/.config/git/allowed_signers`, and key files that share a
  fingerprint.

## 2. Safety (`SAFE-*`)

- **Shell quoting & error handling:** Flag unquoted variable/command expansions
  prone to word-splitting or globbing (especially in `rm`, `mv`, `cp`, loops,
  and path handling). Check that standalone shell scripts set
  `set -eu` / `set -euo pipefail` where appropriate.
- **Destructive aliases/defaults:** Review shortcuts that bypass safety checks
  (e.g., `rm -rf`, silent `git push --force`, `git reset --hard`, disabling
  confirmations).
- **Bootstrap idempotency & blast radius:** Inspect `~/bootstrap.yml` and
  `~/.config/yadm/bootstrap*` for tasks that overwrite user files without
  backup, fail mid-run without safe retry semantics, or run unguarded
  destructive state changes.
- **Repository & symlink health:** Review uncommitted local drift, ahead/behind
  divergence, stashes, broken symlinks in `~` / `~/.config`, and orphaned
  `yadm` alternates or stale rendered templates.
- **Ignore rules:** Check that `~/.config/yadm/ignore` still ignores untracked
  files by default, and that it re-opens every folder holding tracked files;
  otherwise `yadm add <file>` fails for them.

## 3. Performance (`PERF-*`)

- **zsh cold-start thresholds** (`zsh -i -c exit`, median of 5 runs):
  - `< 150 ms`: Good
  - `150–300 ms`: Moderate (worth trimming easy wins)
  - `> 300 ms`: Slow (prioritize profiling with `--zprof`)
- **Completion init (`compinit`):** Flag repeated or uncached `compinit` calls
  that rebuild `.zcompdump` on every shell start instead of caching with `-C`
  (e.g., daily refresh). Check that a refresh resets the dump's date: `compinit`
  leaves an unchanged dump's mtime alone.
- **Eager version managers:** Flag synchronous initialization of heavy tools
  (`nvm`, `pyenv`, `rbenv`, `conda`, `sdkman`, `jenv`) that could be lazy-loaded
  or replaced with faster shims (e.g., `mise`).
- **Repeated init evals:** Flag redundant `eval "$(tool init zsh)"` calls or
  spawning subprocesses on every startup when output can be cached or guarded.
- **Prompt & hook cost:** Check `PROMPT`/`RPROMPT`/`precmd` for slow git calls,
  network calls, or multiple subshells per prompt render.
- **PATH duplication:** Check for duplicate entries or unnecessary loops
  walking missing directories.

## 4. Efficiency & Maintainability (`MAINT-*`)

- **Bootstrap ↔ dotfiles drift:** Compare tools/packages declared in
  `~/.config/yadm/Brewfile` (macOS) and `~/bootstrap.yml` (Linux) against tools
  actually referenced in zsh, git, and editor configs:
  - Referenced in dotfiles but missing from that OS's list (breaks fresh setup).
  - Installed but unused/unreferenced (dead weight).
- **Homebrew trust:** Flag third-party Brewfile packages without
  `trusted: true`. If their trust is lost, `brew upgrade` skips them silently.
- **Duplication across files/alternates:** Look for duplicated config blocks
  across `##os.Darwin` / `##os.Linux` or multiple shell files that could be
  shared or parameterized with `##template`.
- **Dead & stale config:** Identify commented-out legacy blocks, unused
  aliases/functions, and references to removed plugins or tools.
- **zsh file placement hygiene:** Check that environment variables/PATH live in
  the right startup file (`.zshenv` minimal for all shells, `.zprofile` for
  login shell setup, `.zshrc` for interactive-only config).

## 5. Portability (`PORT-*`)

Target environments: **macOS (BSD userland)** and **Ubuntu on WSL2 (GNU
userland)**. The playbook also supports the Linux releases listed in
`~/README.md`.

- **Linux releases:** Check that every `~/bootstrap.yml` package still exists on
  each supported release. If Docker is available, run the playbook in throwaway
  containers.
- **BSD vs. GNU flag mismatches:** Flag non-portable invocations such as
  `sed -i ''` vs. `sed -i`, `date -d` vs. `date -v`, `stat -c` vs. `stat -f`,
  `readlink -f` (absent on older macOS), or GNU-only `xargs -r`.
- **Hardcoded OS paths:** Flag unguarded `/opt/homebrew`, `/usr/local`,
  `/Users/<name>`, `/home/<name>`, or `/mnt/c/...` paths in shared files.
- **Unguarded OS-only commands:** Flag `pbcopy`/`pbpaste`, `open`, `brew`,
  `defaults`, `clip.exe`, `wslview`, `wslpath`, or `explorer.exe` used without
  an OS check or `command -v` guard.
- **yadm alternates & templates:** Check `##os.Darwin`, `##os.Linux`,
  `##class.*`, and `##template` files for missing counterparts, inconsistent
  naming, or stale generated outputs.
- **WSL2 specifics:** Note interop performance issues (slow `/mnt/c` walks or
  PATH pollution from Windows dirs) and line-ending (`CRLF`) hazards where
  relevant.

## 6. Simplicity (`SIMP-*`)

- **Reinvented native features:** Flag custom wrappers/functions that duplicate
  built-in capabilities of `zsh`, `git` aliases/config, `rg`, `fd`, `fzf`, or
  `delta`.
- **Plugin overhead:** Identify heavy plugin managers or plugins doing work
  replaceable by a few lines of native `zsh` configuration.
- **Over-fragmentation:** Flag tiny single-line config files, unnecessary
  indirection layers, or convoluted conditionals that can be flattened without
  losing clarity or portability.
