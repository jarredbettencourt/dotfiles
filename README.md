# Dotfiles

Personal shell, Git, editor and terminal settings managed with [yadm](https://yadm.io/). The working tree is your home directory. Back up conflicting files and review the bootstrap before running it.

## Install

- **macOS (Apple Silicon):** Install Homebrew, then `brew install yadm`. Bootstrap installs the packages and apps in `.config/yadm/Brewfile`.
- **Linux:** Install Git, yadm and Ansible using your distribution's package manager. Fedora doesn't package yadm, so [download the script](https://yadm.io/docs/install#download) there. The playbook targets Ubuntu 26.04+, Debian 13+ and Fedora, and installs command-line tools only.
- **WSL2:** Follow the Linux instructions inside Ubuntu. Run `.config/yadm/windows-setup.ps1` from Windows PowerShell to install the terminal font, configure Windows Terminal, and enable WSL2 mirrored networking.

```sh
yadm clone --no-bootstrap https://github.com/jarredbettencourt/dotfiles.git
yadm bootstrap
```

Run as your normal user. On Linux, Ansible prompts for sudo in interactive terminals; unattended runs require noninteractive sudo access. Open a new Zsh session after setup.

## Git commit signing

Commits and tags are signed with native OpenSSH (`~/.ssh/id_ed25519.pub`) across macOS, Linux, and WSL2. Override `user.signingkey` or signing behavior per machine in `~/.gitconfig.local`, or for work repositories under `~/code/work/` in `~/.gitconfig-work`.

## Machine-local configuration

Keep SSH keys and host aliases in `~/.ssh/`. Set your own Git name, email and optional signing configuration in `~/.gitconfig.local`. Repositories under `~/code/work/` also load `~/.gitconfig-work`. Neither override is tracked. The public HTTPS clone requires no SSH key; configure authenticated push access separately.

## Publishing changes

Bootstrap configures a yadm-only pre-commit hook and installs [Betterleaks](https://github.com/betterleaks/betterleaks) v2 through Homebrew on macOS or a checksum-verified Linux release on x86-64 and ARM64 (including WSL2). The hook requires `betterleaks` on your PATH. It scans staged text additions, not your home directory. Findings are redacted and provider validation and analysis are disabled.

Stage individual paths, never the whole home directory. Untracked files are ignored by default, so add new ones with `yadm add -f <path>`. Review `yadm diff --cached` for private information even when the scanner passes. Keep local yadm settings in `~/.config/yadm/config`.
