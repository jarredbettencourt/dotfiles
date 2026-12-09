---
name: dotfiles-yadm
description: >-
  Use this skill when adding, editing, or troubleshooting dotfiles in `~`,
  `yadm` tracking, or `~/bootstrap.yml`.
---

# Dotfiles (`yadm`) Workflow

1. Use `yadm status`, `yadm diff`, and `yadm list` instead of plain `git` in `~`.
2. Keep configs XDG-compliant under `~/.config/<tool>/` where supported.
3. When adding packages to `~/bootstrap.yml`, update both `fedora_packages` and `ubuntu_packages` (accounting for distro naming differences like `fd` vs `fd-find`), and guard GUI/Flatpak tasks away from WSL (`'microsoft' not in ansible_kernel | lower`).
4. Before tracking anything under `~/.gemini/` or other agent directories, verify it contains no transcripts, caches, auth tokens, private homelab details, or plaintext API keys.
5. If `~/bootstrap.yml` changed and `ansible-playbook` is installed, run `ansible-playbook --syntax-check ~/bootstrap.yml`.
