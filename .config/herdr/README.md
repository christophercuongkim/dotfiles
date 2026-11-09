# herdr configuration

Port of the [tmux config](../tmux/README.md) to [herdr](https://herdr.dev).
Same prefix, same movement keys, same red/black look. tmux stays installed
and untouched; this is a parallel setup.

Written against herdr 0.9.5 (the version in the pinned nixpkgs).

## Concepts

| tmux | herdr |
|------|-------|
| session | workspace |
| window | tab |
| pane | pane |
| server | server (`herdr server stop` ends it) |

Named herdr sessions also exist (`herdr session attach work`), but workspaces
are the intended day-to-day equivalent of tmux sessions.

## Prefix

`C-Space` (same as tmux; herdr default is `C-b`)

## Pane navigation

| Key | Action |
|-----|--------|
| `<prefix> h/j/k/l` | Move between panes (vim-style) |
| `M-Left/Right/Up/Down` | Move between panes (no prefix) |
| `<prefix> "` or `<prefix> -` | Split stacked (inherits cwd) |
| `<prefix> %` or `<prefix> v` | Split side by side (inherits cwd) |
| `<prefix> z` | Zoom pane |
| `<prefix> x` | Close pane |
| `<prefix> r` | Resize mode |

## Tab (window) navigation

| Key | Action |
|-----|--------|
| `S-Left / S-Right` | Previous / next tab |
| `M-H / M-L` | Previous / next tab (vim-style) |
| `<prefix> c` | New tab (no name prompt) |
| `<prefix> 1..9` | Jump to tab |

## Copy mode (vi, built in)

| Key | Action |
|-----|--------|
| `<prefix> [` | Enter copy mode |
| `v` / `Space` | Begin selection |
| `y` / `Enter` | Yank to system clipboard |
| `/` `?` `n` `N` | Search |
| `q` / `Esc` | Leave |

Mouse drag also copies straight to the clipboard (`ui.copy_on_select`).

## Workspaces (sessions)

| Key | Action |
|-----|--------|
| `<prefix> o` or `<prefix> g` | Goto picker, fuzzy search with `/` (replaces sessionx) |
| `<prefix> w` | Workspace navigator |
| `<prefix> N` | New workspace |
| `<prefix> q` | Detach, everything keeps running |

## Persistence (replaces resurrect + continuum)

- Detach and reattach keeps every process running.
- Layout, cwd and focus are saved automatically and restored after a server
  restart. There is no save interval to configure.
- `experimental.pane_history = true` replays recent pane contents after a
  restart, like `@resurrect-capture-pane-contents`. It writes screen contents
  to `~/.config/herdr/session-history.json`, so treat that directory like
  shell history.
- Supported agents (Claude Code, Codex, ...) resume their conversation after a
  restart. Run `herdr integration install claude` once to enable that.

## Theme

Black panels with red (`#ff0000`) accents on the active pane border, active
tab and selection. The base theme is `terminal`, so everything else follows
the ghostty/kitty palette. Status area at the bottom right shows zoom state,
time, date and hostname, matching the old `status-right`.

## Not ported

| tmux feature | Status |
|--------------|--------|
| vim-tmux-navigator (`C-h/j/k/l` shared with nvim) | No herdr equivalent. The nvim plugin stays harmless. Use `<prefix> h/j/k/l` or `M-arrows`; `C-hjkl` inside nvim still moves between nvim splits. |
| tmux-fingers (`<prefix> F`) | No equivalent. Mouse select or copy mode instead. |
| `C-v` rectangle selection in copy mode | herdr copy mode has no block selection. |
| `escape-time`, `TERM`, `terminal-overrides` | Not needed; herdr emulates the terminal itself. |
| `base-index 1`, `renumber-windows` | Tabs are already 1-based and dense. |
| `status-left` session name | Shown in the sidebar and the outer window title instead. |
| Inactive pane border colour (`#333333`) | herdr has no separate token for it; it follows the terminal palette. |

## Applying changes

```sh
herdr config check            # validate
herdr server reload-config    # apply; "partial" means a binding was rejected
```

The config is a read-only Nix store symlink, so the in-app Settings panel
cannot save changes to it. Edit the file and reload instead.
