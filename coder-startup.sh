#!/usr/bin/env bash
# Personal startup hook. The DDEV Coder freeform template runs this, detached,
# on every workspace start. Output goes to /tmp/coder-startup-user.log.
#
# 1. Starts T3 Code, so the workspace is reachable through T3 Connect (phone,
#    other devices) before the desktop app has connected.
# 2. Sets T3's default actions, in case T3 had no settings file at install.
# 3. Installs the libraries T3's browser (headless Chrome) needs. They live
#    outside $HOME, so a recreated container loses them. The sandbox setting
#    that goes with this is in ~/.bash_profile.

set -u

install_browser_libs() {
  local pkgs=(
    libnss3 libatk1.0-0t64 libatk-bridge2.0-0t64 libatspi2.0-0t64 libdbus-1-3
    libx11-6 libxcb1 libxcomposite1 libxdamage1 libxext6 libxfixes3 libxrandr2
    libxkbcommon0 libgbm1 libasound2t64 libexpat1 fontconfig fonts-liberation
  )
  if dpkg -s "${pkgs[@]}" >/dev/null 2>&1; then
    echo "T3 browser libraries already installed."
    return
  fi
  echo "Installing T3 browser libraries..."
  if sudo -n apt-get -o DPkg::Lock::Timeout=300 update -qq &&
    sudo -n DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=300 \
      install -y -qq --no-install-recommends "${pkgs[@]}"; then
    echo "T3 browser libraries installed."
  else
    echo "T3 browser library install failed; the browser will not open." >&2
  fi
}

# Starts the server the way the T3 desktop app does over SSH: with the app's own
# launcher (so the same T3 version), under the app's launch lock, and recorded in
# the app's files. The app then treats it as its own server and keeps updating
# it. A plain `t3 serve` would be used as is and never updated.
# This mirrors T3 internals (packages/ssh/src/tunnel.ts in pingdotgg/t3code). If
# they change, delete this function: the app still starts its own server.
start_t3_server() {
  local base="$HOME/.t3" dir="" d runner port pid
  for d in "$base"/ssh-launch/*/; do
    [ -x "${d}run-t3.sh" ] || continue
    if [ "$(cat "${d}managed" 2>/dev/null)" = managed ]; then dir="$d"; break; fi
    if [ -z "$dir" ] || [ "${d}run-t3.sh" -nt "${dir}run-t3.sh" ]; then dir="$d"; fi
  done
  if [ -z "$dir" ]; then
    echo "The T3 desktop app has not connected here yet; not starting T3."
    return
  fi
  dir="${dir%/}"
  runner="$dir/run-t3.sh"

  exec 9>>"$base/ssh-launch/.launch.lock.guard"
  if ! flock -w 300 9; then
    echo "Another T3 launch is still running; not starting T3." >&2
    return
  fi
  if "$runner" __ssh-helper home-owned "$base" 9>&-; then
    echo "T3 is already running."
    exec 9>&-
    return
  fi
  port=$("$runner" __ssh-helper pick-port "$dir/port" 3773 200 9>&-)
  if [ -z "$port" ]; then
    echo "Could not pick a port for T3." >&2
    exec 9>&-
    return
  fi
  # A login shell, like the app uses, so ~/.bash_profile applies.
  T3CODE_NO_BROWSER=1 nohup bash -l -c \
    'exec "$0" serve --host 127.0.0.1 --port "$1" --base-dir "$2"' \
    "$runner" "$port" "$base" >"$dir/server.log" 2>&1 </dev/null 9>&- &
  pid=$!
  echo "$pid" >"$dir/pid"
  echo "$port" >"$dir/port"
  echo managed >"$dir/managed"
  # Hold the lock until the server answers, so the app doesn't start another.
  if "$runner" __ssh-helper wait-ready "$port" 60000 1000 127.0.0.1 9>&-; then
    echo "T3 is running on port $port (PID $pid, log: $dir/server.log)."
  elif kill -0 "$pid" 2>/dev/null; then
    echo "T3 (PID $pid) is still starting; see $dir/server.log." >&2
  else
    echo "T3 did not start; see $dir/server.log." >&2
    rm -f "$dir/pid" "$dir/port" "$dir/managed"
  fi
  exec 9>&-
}

repo=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
"$repo/bin/t3-default-actions" "$repo/default-actions.json"
start_t3_server
install_browser_libs
