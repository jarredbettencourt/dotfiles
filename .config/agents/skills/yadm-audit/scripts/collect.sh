#!/usr/bin/env sh
# Portable, strictly read-only snapshot collector for yadm-managed dotfiles.
# Designed for both macOS (BSD userland) and Ubuntu/WSL2 (GNU userland).

set -u

NO_TIMING=0
RUN_ZPROF=0

usage() {
  cat <<'EOF'
Usage: collect.sh [options]

Collects a read-only diagnostic snapshot for the yadm-audit skill.

Options:
  --no-timing   Skip zsh interactive startup timing probes
  --zprof       Include a zsh/zprof profile approximation of .zshrc
  -h, --help    Show this help message and exit
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --no-timing) NO_TIMING=1 ;;
    --zprof) RUN_ZPROF=1 ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

section() {
  printf '\n=== %s ===\n' "$1"
}

check_perm_risk() {
  target="$1"
  [ -e "$target" ] || return 0
  perms=$(ls -ld "$target" 2>/dev/null | awk '{print $1}')
  if [ -z "$perms" ]; then
    return 0
  fi
  printf '%s  %s' "$perms" "$target"
  # Characters 5-10 represent group and other rwx bits.
  tail_bits=$(printf '%s' "$perms" | cut -c5-10)
  case "$tail_bits" in
    *r*|*w*|*x*)
      printf '  [WARN: group/other bits set]'
      ;;
  esac
  printf '\n'
}

# 1. Environment
section "Environment"
uname -srm 2>/dev/null || printf 'uname unavailable\n'
if command -v sw_vers >/dev/null 2>&1; then
  sw_vers 2>/dev/null | sed 's/^/macOS: /'
elif [ -r /etc/os-release ]; then
  grep '^PRETTY_NAME=' /etc/os-release 2>/dev/null || true
fi
if [ -r /proc/version ] && grep -qi 'microsoft' /proc/version 2>/dev/null; then
  printf 'WSL: detected\n'
else
  printf 'WSL: not detected\n'
fi
printf 'SHELL: %s\n' "${SHELL:-unset}"
printf 'HOME: %s\n' "${HOME:-unset}"
for tool in zsh yadm git; do
  if command -v "$tool" >/dev/null 2>&1; then
    if [ "$tool" = "yadm" ]; then
      ver=$(yadm version 2>/dev/null | grep 'yadm version')
    else
      ver=$("$tool" --version 2>/dev/null | head -n 1)
    fi
    printf '%s: %s\n' "$tool" "${ver:-installed}"
  else
    printf '%s: NOT FOUND\n' "$tool"
  fi
done

# 2. yadm Repository Health
section "yadm Repository Health"
YADM_OK=0
TRACKED_FILES=""
if ! command -v yadm >/dev/null 2>&1; then
  printf 'yadm is not installed.\n'
elif yadm rev-parse --git-dir >/dev/null 2>&1; then
  YADM_OK=1
  printf 'git-dir: %s\n' "$(yadm rev-parse --git-dir 2>/dev/null)"
  printf '\n-- status --short --branch --\n'
  yadm status --short --branch 2>/dev/null || printf '(status failed)\n'
  stash_count=$(yadm stash list 2>/dev/null | wc -l | awk '{print $1}')
  printf 'stash_count: %s\n' "${stash_count:-0}"
  printf '\n-- object store --\n'
  yadm count-objects -vH 2>/dev/null | grep -E '^(count|size|size-pack|size-garbage):'
  loose_kib=$(yadm count-objects -v 2>/dev/null | awk '$1 == "size:" {print $2}')
  if [ "${loose_kib:-0}" -gt 102400 ]; then
    printf '  [WARN: over 100 MiB of loose objects; look for an accidental bulk yadm add]\n'
  fi
  printf '\n-- yadm config --list --\n'
  yadm config --list 2>/dev/null || printf '(config unavailable)\n'

  TRACKED_FILES=$(yadm list -a 2>/dev/null || true)
  printf '\n-- alternates/templates (##) --\n'
  alt_matches=$(printf '%s\n' "$TRACKED_FILES" | grep '##' || true)
  if [ -n "$alt_matches" ]; then
    printf '%s\n' "$alt_matches"
  else
    printf '(none)\n'
  fi

  printf '\n-- ignore rules --\n'
  # `yadm add <file>` fails for a tracked file whose folder is ignored.
  blocked=$(cd "$HOME" && printf '%s\n' "$TRACKED_FILES" | sed -n 's|/[^/]*$||p' | sort -u |
    yadm check-ignore --no-index --stdin 2>/dev/null || true)
  if [ -n "$blocked" ]; then
    printf '%s\n' "$blocked"
    printf '  [WARN: ignored folders hold tracked files; re-open them in ~/.config/yadm/ignore]\n'
  else
    printf 'ok: no tracked file sits in an ignored folder\n'
  fi

  printf '\n-- encrypt config --\n'
  found_encrypt=0
  for enc in "$HOME/.config/yadm/encrypt" "$HOME/.yadm/encrypt"; do
    if [ -e "$enc" ]; then
      lines=$(wc -l < "$enc" 2>/dev/null | awk '{print $1}')
      printf 'present: %s (%s lines)\n' "$enc" "${lines:-?}"
      found_encrypt=1
    fi
  done
  [ "$found_encrypt" -eq 0 ] && printf '(none)\n'
else
  printf 'yadm repository not accessible or not initialized (continuing non-yadm probes).\n'
fi

# 3. Tracked Files Inventory
section "Tracked Files Inventory"
if [ "$YADM_OK" -eq 1 ]; then
  if [ -n "$TRACKED_FILES" ]; then
    total_tracked=$(printf '%s\n' "$TRACKED_FILES" | wc -l | awk '{print $1}')
  else
    total_tracked=0
  fi
  printf 'total_tracked: %s\n' "$total_tracked"
  if [ "$total_tracked" -gt 400 ]; then
    printf '(showing first 400 of %s)\n' "$total_tracked"
    printf '%s\n' "$TRACKED_FILES" | head -n 400
  elif [ "$total_tracked" -gt 0 ]; then
    printf '%s\n' "$TRACKED_FILES"
  fi
else
  printf '(skipped: yadm unavailable)\n'
fi

# 4. Security & Permission Probes
section "Security & Permission Probes"
printf '%s\n' '-- sensitive path permissions --'
perm_any=0
for p in "$HOME/.ssh" "$HOME/.ssh/config" "$HOME/.gnupg"; do
  if [ -e "$p" ]; then
    check_perm_risk "$p"
    perm_any=1
  fi
done
if [ -d "$HOME/.ssh" ]; then
  for key in "$HOME/.ssh"/id_*; do
    [ -e "$key" ] || continue
    case "$key" in
      *.pub) continue ;;
    esac
    check_perm_risk "$key"
    perm_any=1
  done
fi
[ "$perm_any" -eq 0 ] && printf '(no sensitive paths readable)\n'

printf '\n-- suspicious tracked filenames --\n'
if [ "$YADM_OK" -eq 1 ] && [ -n "$TRACKED_FILES" ]; then
  susp=$(printf '%s\n' "$TRACKED_FILES" \
    | grep -E -i '(^|/)\.env($|\.|_)|(^|/)id_(rsa|ed25519|ecdsa|dsa)($|\.)|\.(pem|key)$|credentials|secret|token|(^|/)\.(netrc|npmrc|pypirc)$' \
    | grep -E -i -v '\.(pub|example|sample|template)$' || true)
  if [ -n "$susp" ]; then
    printf '%s\n' "$susp"
  else
    printf '(none matched)\n'
  fi
else
  printf '(skipped: yadm unavailable)\n'
fi

printf '\n-- git SSH signing config --\n'
# Prints effective values: "$@" is a config reader that applies includes and repo overrides.
show_signing() {
  printf '[%s]\n' "$1"
  shift
  for cfg in gpg.format commit.gpgsign user.signingkey; do
    val=$("$@" --get "$cfg" 2>/dev/null || true)
    printf '%s: %s\n' "$cfg" "${val:-unset}"
    if [ "$cfg" = "user.signingkey" ] && [ -n "$val" ]; then
      # Expand leading ~ safely without eval.
      case "$val" in
        \~/*) expanded="$HOME/${val#\~/}" ;;
        *) expanded="$val" ;;
      esac
      case "$expanded" in
        /*)
          if [ -e "$expanded" ]; then
            printf '  signingkey_path_exists: yes (%s)\n' "$expanded"
          else
            printf '  signingkey_path_exists: NO (%s)\n' "$expanded"
          fi
          ;;
      esac
    fi
  done
}
if command -v git >/dev/null 2>&1; then
  show_signing 'default' git -C "$HOME" config
  [ "$YADM_OK" -eq 1 ] && show_signing 'yadm repo' yadm gitconfig
  printf '\n-- public keys (same fingerprint = same key) --\n'
  for key in "$HOME"/.ssh/*.pub; do
    [ -r "$key" ] || continue
    printf '%s  %s\n' "$(ssh-keygen -lf "$key" 2>/dev/null | awk '{print $2}')" "${key##*/}"
  done | sort
  if [ "$YADM_OK" -eq 1 ]; then
    printf '\n-- commit signers (G good, N unsigned, U not in allowed_signers) --\n'
    yadm log --format='%G? %GK' 2>/dev/null | sort | uniq -c
  fi
else
  printf '(git unavailable)\n'
fi

# 5. Safety & Syntax Probes
section "Safety & Syntax Probes"
printf '%s\n' '-- broken symlinks --'
broken_found=0
if [ -d "$HOME" ]; then
  b_home=$(find "$HOME" -maxdepth 1 -type l ! -exec test -e {} \; -print 2>/dev/null || true)
  if [ -n "$b_home" ]; then
    printf '%s\n' "$b_home"
    broken_found=1
  fi
fi
if [ -d "$HOME/.config" ]; then
  b_cfg=$(find "$HOME/.config" -maxdepth 3 -type l ! -exec test -e {} \; -print 2>/dev/null || true)
  if [ -n "$b_cfg" ]; then
    printf '%s\n' "$b_cfg"
    broken_found=1
  fi
fi
[ "$broken_found" -eq 0 ] && printf '(none detected)\n'

printf '\n-- shell syntax checks --\n'
if [ "$YADM_OK" -eq 1 ] && [ -n "$TRACKED_FILES" ]; then
  syntax_errors=0
  syntax_checked=0
  tmp_list=$(mktemp 2>/dev/null || printf '/tmp/yadm-audit-files.%s' "$$")
  printf '%s\n' "$TRACKED_FILES" > "$tmp_list"
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    full="$HOME/$rel"
    [ -f "$full" ] && [ -r "$full" ] || continue
    case "${rel##*/}" in
      .zshrc|.zshenv|.zprofile|.zlogin|.zlogout|.zsh_aliases|*.zsh) checker='zsh' ;;
      .bashrc|.bash_profile|.bash_aliases) checker='bash' ;;
      *)
        # Other scripts (yadm bootstrap, git hooks, *.sh) are identified by shebang.
        case "$(head -n 1 "$full" 2>/dev/null)" in
          '#!'*zsh*) checker='zsh' ;;
          '#!'*bash*) checker='bash' ;;
          '#!'*sh*) checker='sh' ;;
          *) continue ;;
        esac
        ;;
    esac
    command -v "$checker" >/dev/null 2>&1 || continue
    syntax_checked=$((syntax_checked + 1))
    if ! "$checker" -n "$full" 2>&1; then
      printf '  [FAIL %s -n] %s\n' "$checker" "$rel"
      syntax_errors=$((syntax_errors + 1))
    fi
  done < "$tmp_list"
  rm -f "$tmp_list"
  printf 'checked: %s, errors: %s\n' "$syntax_checked" "$syntax_errors"
else
  printf '(skipped: yadm unavailable)\n'
fi

# 6. Performance Probes
section "Performance Probes"
if [ "$NO_TIMING" -eq 1 ]; then
  printf '(skipped: --no-timing)\n'
elif ! command -v zsh >/dev/null 2>&1; then
  printf '(skipped: zsh unavailable)\n'
else
  if command -v python3 >/dev/null 2>&1; then
    python3 - <<'PY'
import subprocess, time

times = []
for _ in range(5):
    t0 = time.perf_counter()
    res = subprocess.run(["zsh", "-i", "-c", "exit"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    t1 = time.perf_counter()
    if res.returncode == 0:
        times.append((t1 - t0) * 1000.0)

if times:
    times.sort()
    mid = times[len(times) // 2]
    print(f"zsh -i -c exit (n={len(times)}): min={times[0]:.1f}ms median={mid:.1f}ms max={times[-1]:.1f}ms")
else:
    print("zsh timing failed: no successful runs")
PY
  elif command -v perl >/dev/null 2>&1; then
    perl -MTime::HiRes=time -e '
      my @t;
      for (1..5) {
        my $t0 = time();
        my $rc = system("zsh -i -c exit >/dev/null 2>&1");
        my $t1 = time();
        push @t, ($t1 - $t0) * 1000 if $rc == 0;
      }
      if (@t) {
        @t = sort { $a <=> $b } @t;
        my $mid = $t[int(@t/2)];
        printf "zsh -i -c exit (n=%d): min=%.1fms median=%.1fms max=%.1fms\n", scalar(@t), $t[0], $mid, $t[-1];
      } else {
        print "zsh timing failed: no successful runs\n";
      }
    '
  else
    printf '(skipped: neither python3 nor perl available for sub-second timing)\n'
  fi
fi

if [ "$RUN_ZPROF" -eq 1 ]; then
  printf '\n-- zprof approximation (.zshrc) --\n'
  if command -v zsh >/dev/null 2>&1; then
    printf '(Note: approximates interactive startup by sourcing .zshrc directly.)\n'
    zsh -c 'zmodload zsh/zprof; rc="${ZDOTDIR:-$HOME}/.zshrc"; [ -r "$rc" ] && source "$rc"; zprof | head -n 25' 2>&1 || true
  else
    printf '(skipped: zsh unavailable)\n'
  fi
fi

# 7. Bootstrap & Tool Availability
section "Bootstrap & Tool Availability"
printf '%s\n' '-- bootstrap files --'
boot_found=0
if [ -r "$HOME/bootstrap.yml" ]; then
  lines=$(wc -l < "$HOME/bootstrap.yml" 2>/dev/null | awk '{print $1}')
  printf 'present: %s (%s lines)\n' "$HOME/bootstrap.yml" "${lines:-?}"
  boot_found=1
fi
for b in "$HOME/.config/yadm"/bootstrap*; do
  if [ -e "$b" ]; then
    lines=$(wc -l < "$b" 2>/dev/null | awk '{print $1}')
    printf 'present: %s (%s lines)\n' "$b" "${lines:-?}"
    boot_found=1
  fi
done
[ "$boot_found" -eq 0 ] && printf '(none found/readable)\n'

if [ -r "$HOME/.config/yadm/Brewfile" ] && command -v brew >/dev/null 2>&1; then
  printf '\n-- Brewfile --\n'
  HOMEBREW_NO_AUTO_UPDATE=1 brew bundle check --no-upgrade --verbose --file="$HOME/.config/yadm/Brewfile" 2>&1 | head -n 40
fi

printf '\n-- common tools --\n'
case "$(uname -s)" in
  Darwin) os_tools='brew yq' ;;
  *) os_tools='ansible-playbook' ;;
esac
# shellcheck disable=SC2086 # word splitting is intended
for tool in yadm git zsh rg fd fzf delta jq tmux nvim $os_tools; do
  if path=$(command -v "$tool" 2>/dev/null); then
    printf '  [ok]      %-18s %s\n' "$tool" "$path"
  else
    printf '  [missing] %-18s\n' "$tool"
  fi
done
