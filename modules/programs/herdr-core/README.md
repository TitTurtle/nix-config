# herdr-core and rcl

`mine.programs.herdr-core.enable` installs two commands:

- `hc`: herdr-core, pinned from Herdr's release (`package.nix`). It keeps
  terminals and agents alive, and it is what the Herdr apps talk to: the
  desktop app (`herdr-app` cask) on this Mac, and the phone app over Tailscale
  SSH. Telemetry is off.
- `rcl`: starts Claude Code or Antigravity in herdr-core, in the app's space
  for the repo, so the session shows on the Mac and on the phone.

Sessions started with plain `claude` or `agy`, or in the Herdr TUI (`herdr`),
do not show in the apps. Start them with `rcl`.

## rcl

```
rcl [name] [-d dir] [-a claude|agy] [-c | -r id] [-y] [--bg] [-- args...]
```

| Option | |
|---|---|
| `name` | terminal name (default: `<agent>-<folder>`), made unique with `-2`, `-3` |
| `-d DIR` | folder to start in (default: ask, the current one) |
| `-a AGENT` | `claude` or `agy` (Antigravity) (default: ask, `claude`) |
| `-c` | continue the most recent conversation in that folder |
| `-r ID` | resume the conversation with that id |
| `-y` | take the defaults without asking |
| `--bg` | do not attach here afterwards |
| `--` | the rest goes to the agent as is |

It asks the folder and the agent, starts the session in the Herdr app's space
for that repo (a new tab, named after the session), then attaches it here.
`ctrl+\` detaches; the session keeps running.

```bash
rcl                          # ask, then start and attach
rcl api -y                   # claude in this folder, terminal "api"
rcl -a agy -d ~/dev/front    # Antigravity in ~/dev/front
ssh <mac> rcl -y --bg        # start one from another machine, no attach
```

### Move a plain `claude` session into rcl

A running process cannot move into herdr-core; its conversation can. Quit it
first (`/exit`), so two processes do not write the same conversation, then in
the same folder:

```bash
rcl -y -c                    # continue the last conversation here
rcl -y -r <id>               # a given one: the id Claude prints when it quits
rcl -y -- --resume           # Claude's picker, in the attached terminal
rcl -a agy -y -c             # same for Antigravity
```

### Look after sessions

```bash
hc ls                        # running sessions
hc attach <name>             # open one here (ctrl+\ detaches)
hc kill <name>; hc rm <name> # end one, then remove it from the lists
```

## How the space is chosen

The space is keyed on the git repo root, or the folder outside a repo. If the
app is open and has a space for that folder, `rcl` uses it; otherwise it labels
the session with `sp` + the md5 of the path, which the app turns into a space
and reuses for later sessions. Tabs are renamed after the session only while
the app is open (`herdr-app do tab.rename`).

## Updating herdr-core

`hc update` cannot write to the store. Take the new `url` and `sha256` for
`macos-aarch64` from https://releases.herdr.dev/core/latest.json into
`package.nix`, then switch.
