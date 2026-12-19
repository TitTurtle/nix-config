# rcl — start a Claude Code or Antigravity session in herdr-core, so it shows
# in the Herdr app on this Mac and on the phone. Built by default.nix into a
# writeShellApplication (gum, git, jq pinned; hc, claude, agy from PATH).
#
# The session lands in the app's space for its git repo (or folder): the one
# the app already has for that folder, else a space with an id derived from
# the path, so later sessions there become tabs of the same space.

usage() {
  cat <<'EOF'
rcl: start Claude Code or Antigravity in herdr-core, so the session shows in
the Herdr app on this Mac and in the Herdr phone app (over Tailscale SSH).

Usage: rcl [name] [-d dir] [-a claude|agy] [-c | -r id] [-y] [--bg] [-- args...]

  name      terminal name (default: <agent>-<folder>), made unique with -2, -3
  -d DIR    folder to start in (default: ask, the current one)
  -a AGENT  claude or agy, Antigravity (default: ask, claude)
  -c        continue the most recent conversation in that folder
  -r ID     resume the conversation with that id
  -y        take the defaults without asking
  --bg      do not attach here afterwards
  --        the rest goes to the agent as is

It asks the folder and the agent, starts the session in the Herdr app's space
for that repo (a new tab, named after the session), then attaches it here:
ctrl+\ detaches, the session keeps running.

Examples
  rcl                          ask, then start and attach
  rcl api -y                   claude in this folder, terminal "api"
  rcl -a agy -d ~/dev/front    Antigravity in ~/dev/front
  ssh <mac> rcl -y --bg        start one from another machine, no attach

Move a session started with plain `claude` (or `agy`) into rcl
  quit it first (/exit), then in the same folder:
  rcl -y -c                    continue the last conversation here
  rcl -y -r <id>               a given one: the id Claude prints when it quits
  rcl -y -- --resume           Claude's picker, in the attached terminal
  rcl -a agy -y -c             same for Antigravity

Look after sessions
  hc ls                        running sessions
  hc attach <name>             open one here (ctrl+\ detaches)
  hc kill <name>; hc rm <name> end one, then remove it from the lists
EOF
}

name=""
dir=""
agent=""
yes=0
bg=0
resume=()
agent_args=()

while [ "$#" -gt 0 ]; do
  case "$1" in
    -d) dir="${2:?-d needs a folder}"; shift 2 ;;
    -a) agent="${2:?-a needs claude or agy}"; shift 2 ;;
    -c) resume=(--continue); shift ;;
    -r) resume=(--resume "${2:?-r needs a conversation id}"); shift 2 ;;
    -y) yes=1; shift ;;
    --bg) bg=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --) shift; agent_args=("$@"); break ;;
    -*) echo "rcl: unknown option $1" >&2; usage >&2; exit 2 ;;
    *) name="$1"; shift ;;
  esac
done

# Without a terminal (ssh host rcl ..., a script) there is nobody to ask.
interactive=0
if [ -t 0 ] && [ -t 1 ] && [ "$yes" -eq 0 ]; then interactive=1; fi

if [ -z "$dir" ]; then
  dir="$PWD"
  if [ "$interactive" -eq 1 ] && ! gum confirm "Start in $dir?" --default=true; then
    dir="$(gum input --header "Folder" --value "$dir")"
  fi
fi
dir="${dir/#\~/$HOME}"
[ -d "$dir" ] || { echo "rcl: no such folder: $dir" >&2; exit 1; }
dir="$(cd "$dir" && pwd -P)"

if [ -z "$agent" ]; then
  agent="claude"
  if [ "$interactive" -eq 1 ]; then
    agent="$(gum choose --header "Agent" --selected claude claude antigravity)"
  fi
fi
case "$agent" in
  claude) cmd=(claude) ;;
  agy|antigravity) agent="agy"; cmd=(agy) ;;
  *) echo "rcl: unknown agent $agent (claude or agy)" >&2; exit 2 ;;
esac

# hc names: 1-32 of a-z 0-9 - _, unique among live terminals.
slug() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9_-' '-' | cut -c1-32; }
name="$(slug "${name:-$agent-$(basename "$dir")}")"
live="$(hc ls --json | jq -r '.terminals[] | .name // empty')"
base="$(printf '%s' "$name" | cut -c1-29)"
n=2
while printf '%s\n' "$live" | grep -qx -- "$name"; do
  name="$base-$n"
  n=$((n + 1))
done

# One space per repo: reuse the app's space for that folder when it has one.
root="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null || printf '%s' "$dir")"
app_running=0
if pgrep -x Herdr >/dev/null && command -v herdr-app >/dev/null; then app_running=1; fi
space=""
if [ "$app_running" -eq 1 ]; then
  space="$(herdr-app ls 2>/dev/null | jq -r --arg f "$root" \
    'first(.spaces[] | select(.machine == null and .folder == $f) | .id) // empty' || true)"
fi
if [ -z "$space" ]; then
  space="sp$(printf '%s' "$root" | md5sum | cut -c1-32)"
fi
tab="tb$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')"

hc run --bg --keep --no-parent --name "$name" --cwd "$dir" \
  --label "herdr.space=$space" --label "herdr.tab=$tab" \
  -- "${cmd[@]}" "${resume[@]}" "${agent_args[@]}" >/dev/null

# The tab is called by its number until the app names it; best effort.
if [ "$app_running" -eq 1 ]; then
  for _ in 1 2 3 4 5 6; do
    if herdr-app ls 2>/dev/null | jq -e --arg t "$tab" 'any(.spaces[].tabs[]; .id == $t)' >/dev/null; then
      herdr-app "do" tab.rename --id "$tab" --name "$name" >/dev/null 2>&1 || true
      break
    fi
    sleep 0.5
  done
fi

echo "rcl: $name ($agent) in $dir"

if [ "$bg" -eq 0 ] && [ -t 0 ] && [ -t 1 ]; then
  echo "rcl: attaching; ctrl+\\ detaches, it keeps running"
  exec hc attach "$name"
fi
echo "rcl: hc attach $name to open it here"
