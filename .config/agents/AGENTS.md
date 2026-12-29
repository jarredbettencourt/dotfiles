# Global Agent Preferences

## Communication & Working Style
- Be concise and direct; lead with the answer or action.
- Inspect existing conventions and files before editing.
- Make minimal, focused changes; avoid unrequested refactors.
- Verify changes with the project's tests, linter, or a quick dry run before finishing.
- Ask before taking destructive, irreversible, or network-exposed actions.

## Environment
- macOS; default shell is zsh (`~/.config/zsh/`).
- Home environment: Ubuntu on Windows via WSL2; default shell is zsh (`~/.config/zsh/`).
- Dotfiles are managed with `yadm` (`~/.local/share/yadm/repo.git`) and bootstrapped with `yadm bootstrap` (Brewfile on macOS, `~/bootstrap.yml` on Linux).
- Prefer modern CLI tools when available: `rg`, `fd`, `fzf`, `delta`.

## Git and GitHub Conventions
- Default branch is `main`; pulls use rebase and merges are fast-forward only.
- Commits and tags are cryptographically signed (SSH) — never pass `--no-gpg-sign` or `--no-verify` unless asked.
- Never force-push to `main`; use `--force-with-lease` on feature branches only when requested.
- Follow `~/.gitmessage`: imperative capitalized subject <=50 chars (no trailing period), blank line, body explaining *what/why* wrapped at 72 chars.
- Never commit secrets, tokens, or `.env` files.
- Never add AI co-author trailers or AI attribution to commits, PRs, issues, comments, or other GitHub content; human co-authors are fine.
- When mentioning a GitHub issue, pull request, or workflow run, use a Markdown link with its full URL, never bare `#123` text.
- Use inline review comments only; do not post top-level issue or PR comments unless explicitly asked.
