# Dotfiles

Personal shell, Git, editor and terminal settings managed with [yadm](https://yadm.io/). The working tree is your home directory. Back up conflicting files and review the bootstrap before running it.

## Install

- **macOS (Apple Silicon):** Install Homebrew, then `brew install yadm`. Bootstrap installs the packages and apps in `.config/yadm/Brewfile`.
- **Linux:** Install Git, yadm and Ansible using your distribution's package manager. The playbook targets Ubuntu/Debian and Fedora. Desktop packages are enabled by default outside WSL.
- **WSL2:** Follow the Linux instructions inside Ubuntu. Bootstrap selects the WSL class and skips desktop packages. Optionally run `.config/yadm/windows-setup.ps1` from Windows PowerShell to install the terminal font and update Windows Terminal settings.

```sh
yadm clone --no-bootstrap https://github.com/jarredbettencourt/dotfiles.git
yadm bootstrap
```

Run as your normal user. On Linux, Ansible prompts for sudo access. For a headless Linux host, run `ansible-playbook ~/bootstrap.yml --ask-become-pass -e install_desktop=false` **instead of** `yadm bootstrap` after cloning. Open a new Zsh session after setup.

## Machine-local configuration

Keep SSH keys and host aliases in `~/.ssh/`. Set your own Git name, email and optional signing configuration in `~/.gitconfig.local`. Repositories under `~/code/work/` also load `~/.gitconfig-work`. Neither override is tracked. The public HTTPS clone requires no SSH key; configure authenticated push access separately.

## Publishing changes

Bootstrap configures a yadm-only pre-commit hook. Install [Gitleaks](https://github.com/gitleaks/gitleaks) v8.19 or newer before committing (included in the Brewfile). The hook checks staged changes, not every file in your home directory.

Stage individual paths, never the whole home directory. Review `yadm diff --cached` for private information even when the scanner passes. Keep local yadm settings in `~/.config/yadm/config`.
