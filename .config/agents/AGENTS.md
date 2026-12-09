# Global Agent Preferences

## Communication & Working Style
- Be concise and direct; lead with the answer or action.
- Inspect existing conventions and files before editing.
- Make minimal, focused changes; avoid unrequested refactors.
- Verify changes with the project's tests, linter, or a quick dry run before finishing.
- Ask before taking destructive, irreversible, or network-exposed actions.

## Environment
- OS: Linux (Fedora, Ubuntu, or WSL2); default shell is zsh (`~/.config/zsh/`).
- Dotfiles are managed with `yadm` (`~/.local/share/yadm/repo.git`) and bootstrapped via `~/bootstrap.yml`.
- Prefer modern CLI tools when available: `rg`, `fd`, `fzf`, `delta`.

## Git Conventions
- Default branch is `main`; pulls use rebase and merges are fast-forward only.
- Commits and tags are GPG-signed — never pass `--no-gpg-sign` or `--no-verify` unless asked.
- Never force-push to `main`; use `--force-with-lease` on feature branches only when requested.
- Follow `~/.gitmessage`: imperative capitalized subject <=50 chars (no trailing period), blank line, body explaining *what/why* wrapped at 72 chars.
- Never commit secrets, tokens, or `.env` files.
