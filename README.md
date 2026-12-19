# Dotfiles

Personal shell, Git, editor and terminal settings managed with [yadm](https://yadm.io/). The working tree is your home directory. Back up conflicting files and review the bootstrap before running it.

## Install

- **macOS (Apple Silicon):** Install Homebrew, then `brew install yadm`. Bootstrap installs the packages and apps in `.config/yadm/Brewfile`.
- **Linux:** Install Git, yadm and Ansible using your distribution's package manager. The playbook targets Ubuntu/Debian and Fedora. Desktop packages are enabled by default outside WSL.
- **WSL2:** Follow the Linux instructions inside Ubuntu. Bootstrap selects the WSL class and skips desktop packages. Run `.config/yadm/windows-setup.ps1` from Windows PowerShell to install 1Password and the terminal font, or install 1Password separately.

```sh
yadm clone --no-bootstrap https://github.com/jarredbettencourt/dotfiles.git
yadm bootstrap
```

Run as your normal user. For a headless Linux host, use `YADM_HEADLESS=1 yadm bootstrap` to skip desktop packages. On Linux, Ansible prompts for sudo in interactive terminals; unattended runs require noninteractive sudo access. Open a new Zsh session after setup.

## Personal Git signing on WSL

On x64 Windows, enable the [1Password SSH agent](https://www.1password.dev/ssh/integrations/wsl.md) in 1Password for Windows. Keep WSL interop and Windows PATH integration enabled. Git uses `ssh.exe` for SSH remotes and `op-ssh-sign-wsl.exe` for commit and tag signing. SSH host aliases belong in Windows `%USERPROFILE%\\.ssh\\config`. No Linux relay is required.

For an existing clone, run `yadm bootstrap` inside WSL after pulling. Check `ssh-add.exe -l` and `command -v op-ssh-sign-wsl.exe`. If the signer isn't on PATH or you use a different key, copy 1Password's **Configure Commit Signing → WSL** snippet into `~/.gitconfig.local`. Repository-local signing settings take precedence.

## Machine-local configuration

Keep SSH keys and host aliases in `~/.ssh/`. Set your own Git name, email and optional signing configuration in `~/.gitconfig.local`. Repositories under `~/code/work/` also load `~/.gitconfig-work`. Neither override is tracked. The public HTTPS clone requires no SSH key; configure authenticated push access separately.

## Publishing changes

Bootstrap configures a yadm-only pre-commit hook and installs [Betterleaks](https://github.com/betterleaks/betterleaks) v2 through Homebrew on macOS or a checksum-verified Linux release on x86-64 and ARM64 (including WSL2). The hook requires `betterleaks` on your PATH. It scans staged text additions, not your home directory. Findings are redacted and provider validation and analysis are disabled.

Stage individual paths, never the whole home directory. Review `yadm diff --cached` for private information even when the scanner passes. Keep local yadm settings in `~/.config/yadm/config`.
