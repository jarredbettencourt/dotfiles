---
name: git-commit
description: >-
  Use this skill when the user asks to stage changes, write a commit message,
  or create a git commit following personal repository conventions.
---

# Git Commit Workflow

1. Inspect changes with `git status` and `git diff --staged` (and `git diff` if nothing is staged).
2. Check for accidental files (`.env`, secrets, debug logs, temp files) before staging.
3. Group unrelated edits into separate logical commits when practical.
4. Draft the message following `~/.gitmessage` (Chris Beams' 7 rules):
   - Subject: imperative mood, capitalized, <=50 chars, no trailing period.
   - Blank line between subject and body.
   - Body (when non-trivial): explain **what** and **why** (not *how*), wrapped at 72 chars. Include a ticket/issue ID if present in the branch name or context.
   - Add `Co-authored-by:` trailer(s) after a blank line when applicable.
5. Commit normally, preserving GPG signing configured in `~/.gitconfig`.
6. Verify with `git log -1 --stat`.
