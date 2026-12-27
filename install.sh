#!/usr/bin/env bash
# Link these scripts into the home directory of a DDEV Coder workspace. Safe to
# re-run. Files already there that differ are kept as <file>.bak.
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

link() {
  mkdir -p "$(dirname "$2")"
  if [ -e "$2" ] && [ ! -L "$2" ] && ! cmp -s "$1" "$2"; then
    mv "$2" "$2.bak"
    echo "Kept the previous $2 as $2.bak"
  fi
  ln -sfn "$1" "$2"
}

for script in ddev-worktree-up ddev-worktree-down ddev-site-open t3-default-actions; do
  link "$repo/bin/$script" "$HOME/.local/bin/$script"
done
link "$repo/coder-startup.sh" "$HOME/.coder-startup.sh"
# A copy, and only if missing: "t3 install" and "t3 update" write to this file.
[ -e "$HOME/.local/bin/t3" ] || install -D -m 755 "$repo/bin/t3" "$HOME/.local/bin/t3"

if ! grep -qs T3CODE_SERVER_BROWSER_SANDBOX "$HOME/.bash_profile"; then
  # Without a .bash_profile, login shells read .profile; keep that working.
  [ -e "$HOME/.bash_profile" ] || echo '[ ! -f ~/.profile ] || . ~/.profile' > "$HOME/.bash_profile"
  cat >> "$HOME/.bash_profile" <<'PROFILE'

# T3 Code's browser: Chrome's sandbox can't start in this container (the Docker
# host's AppArmor blocks it), so run without it. The T3 desktop app launches the
# server through a login shell, which reads this file.
export T3CODE_SERVER_BROWSER_SANDBOX=0
PROFILE
fi
"$repo/bin/t3-default-actions" "$repo/default-actions.json"
echo "Installed from $repo"
