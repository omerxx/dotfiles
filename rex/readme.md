# Rex custom configuration

Source of truth: [`init.lua`](init.lua). This directory is available as
`~/.config/rex/` and lives in `~/dotfiles/rex/` through a symlink.

All customizations below are declared in `init.lua`. The existing Rexessions
integration additionally loads `~/projects/rexessions/init.lua` and its scripts.
Copy mode uses Rex's native action; minimize/restore has its code inline. No
background listener is needed. Built-in Rex shortcuts remain unless overridden; this file does not
clear all Rex defaults.

## Prefix and tabs

**Prefix = Ctrl+A**, followed by the second key. Rex expresses this as sequences
such as `ctrl+a>c`, not a separate prefix setting. Escape cancels a pending
sequence. These shortcuts apply in normal mode; the preserved exclusive modes
below have their own bindings.

| After Ctrl+A | Action |
| --- | --- |
| **Ctrl+A** | Next tab, cycling through tabs. With two tabs, toggles between them; with one, stays there. Not last-used-tab history. |
| `1`–`9` | Select the corresponding tab, numbered from 1. `9` means tab 9, not the last tab. |
| `c` or `Ctrl+c` | New tab. Keep Ctrl held while pressing A then C, or release it before C. |
| `Shift+H` | Previous adjacent tab, not last-used tab |
| `r` or `Ctrl+r` | Rename tab. Keep Ctrl held while pressing A then R, or release it before R. Replaces the former repeat-resize shortcut. |
| `o` | Rexessions fuzzy session picker with terminal previews |
| `u` | Find URLs in the focused pane’s scrollback with a floating fzf picker |
| `Shift+S` or `Shift+'` (`"` on US keyboards) | Built-in session switcher |
| `Shift+R` | Reload configuration |

Double Ctrl+A **no longer sends Ctrl+A to the terminal**. No replacement
passthrough shortcut is configured. Use `Home` or the application's own
alternative where appropriate.

## Panes

| After Ctrl+A | Action |
| --- | --- |
| `h` / `j` / `k` / `l` | Focus left / down / up / right |
| `v` | Split right |
| `s` | Split down |
| `Shift+Backslash` (pipe on US keyboards) | Split down; preserved migration binding |
| `z` | Toggle zoom |
| `x` | **Move pane down**, not close it; preserved migration binding |
| `p` | Create a new floating terminal, not toggle an existing scratchpad |
| `m` | Minimize focused floating layer, or restore/pick a minimized layer |
| `,` / `.` | Resize toward left / right by 20 |
| `-` / `=` | Resize toward down / up by 7 |

The legacy `repeat` resize mode remains defined but has no entry shortcut.
Its former Ctrl+A Ctrl+R binding now renames tabs. If entered explicitly,
`,`, `.`, `-`, and `=` repeat the same resize operations without the prefix;
Enter or Escape leaves the mode.

### Floating minimize/restore

`Ctrl+A m` examines the source pane's **current tab**:

1. If a visible floating layer has focus, minimize it. Its processes keep running.
2. Otherwise, restore and focus the only minimized floating layer.
3. If several are minimized, open an fzf picker. Enter restores the selection;
   Escape cancels.
4. If none are minimized, do nothing. Tiled panes are never minimized.

The operation acts on a whole floating layer, including any splits inside it.
If another visible float receives focus after minimization, the next invocation
minimizes that float rather than restoring a hidden one. Focus a tiled pane to
request restoration in that case. Rex refuses to minimize a tab's last visible
pane.

The restore picker occupies 80% of the tab's width and height, displays pane
labels with numbered rows, and ignores global `FZF_DEFAULT_OPTS` and
`FZF_DEFAULT_OPTS_FILE`. The new-floating-pane action uses Rex's own sizing.

## URL picker

**Ctrl+A u** opens [rex-fzf-url](https://github.com/devert/rex-fzf-url), installed
at `~/.config/rex/plugins/rex-fzf-url`. Type to fuzzy-filter; Enter opens the
selection in your browser, Ctrl+Y copies it and closes the picker, Tab selects
multiple URLs, and Escape cancels.

The plugin reads the focused pane’s screen and scrollback, capped at the most
recent 512 KiB by default. It cannot retrieve history held internally by a
fullscreen application rather than Rex’s terminal scrollback.

## Copy mode / scrollback

**Ctrl+A [** enters Rex's native copy mode (`pane.copy_mode.enter`), the same
action as **Cmd+Shift+C**. The default shortcut remains unchanged.

- `h/j/k/l`, word motions, `gg` / `G`, and `/` navigate and search.
- `v`, `Shift+V`, and `Ctrl+V` select characters, lines, and blocks.
- `y` or Enter copies the selection to the clipboard and exits copy mode.
- `q` or Escape exits copy mode.

No Neovim popup, capture file, or external clipboard provider is used.

## Other normal-mode shortcuts

| Key | Action |
| --- | --- |
| `Alt+n` | Split best fit |
| `Alt+h/j/k/l` or `Alt+Left/Down/Up/Right` | Focus the corresponding pane |
| `Ctrl+g` | Enter locked mode |
| `Ctrl+n` | Enter resize mode |
| `Ctrl+s` | Enter the migrated scroll mode; **not** native copy mode |
| `Ctrl+x` | Enter session mode |
| `Ctrl+t` | Enter tab mode |
| `Alt+r` | Enter migrated rename-tab mode; does not itself rename a tab |
| `Ctrl+b` | Enter the migrated tmux mode |
| `Ctrl+q` | Toggle Rex window full screen (from the WezTerm migration) |
| `Ctrl+'` | Clear terminal screen and scrollback (from the WezTerm migration) |

These bindings can intercept keys normally used by terminal applications.

## Preserved Zellij-style modes

The migrated modes remain **exclusive**: unbound keys are ignored instead of
being sent to the terminal. They are separate from the normal Ctrl+A sequences.
The `repeat` mode above is separate from these Zellij-style modes.

### Shared modal controls

In every unlocked migrated mode:

- `Ctrl+g` enters `locked`.
- `Alt+n` splits best fit; `Alt+h/j/k/l` and Alt+arrows focus panes, staying in
  the mode.
- `Ctrl+a` enters `pane` unless already in `pane`. This is **not** the normal
  Ctrl+A prefix while an exclusive mode is active.
- `Ctrl+n` enters `resize`, except that it exits all modes from `resize`.
- `Ctrl+t` enters `tab`, except that it exits all modes from `tab`.
- `Ctrl+s` enters `scroll`; from `scroll` it exits all modes, and from
  `entersearch` it enters `scroll`.
- `Ctrl+x` enters `session`; from `session` it enters `scroll` instead.
- `Alt+r` enters `renametab` unless already there.
- `Ctrl+b` enters `tmux`, except in `tmux`, `scroll`, and `search`.
- Enter exits all modes except in `entersearch`, where it enters `search`.
- Explicit Escape bindings exit all modes except in `entersearch`, where Escape
  enters `scroll`. `renametab` and `renamepane` have no explicit Escape binding;
  Rex's default Escape behavior leaves the current mode.

Locked mode has only its explicit `Ctrl+g` binding to exit all modes. Rex also
provides default Escape-to-leave-current-mode behavior.

### Mode-specific keys

Keys marked **return** run their action and then exit all modes via the custom
`then_normal` action. Other listed actions stay in the mode unless stated.

| Mode | Keys and behavior |
| --- | --- |
| `resize` | `h/j/k/l` or arrows resize left/down/up/right using Rex's default amount; `Ctrl+n` exits all modes. |
| `pane` | `h/j/k/l` or arrows focus panes; `n` splits best fit; `d` splits down; `x` closes pane; `z` zooms. All **return**. |
| `tab` | `h`, `k`, Left, Up select previous tab; `j`, `l`, Down, Right select next; `n` creates tab; `x` closes tab; `b` moves pane into a new tab; `1`–`9` select numbered tabs. All **return**. `Ctrl+t` exits all modes. |
| `scroll` | `Ctrl+s` exits all modes. No actual scroll motions were migrated. |
| `search` | `Ctrl+/` exits all modes. No actual search implementation was migrated. |
| `entersearch` | Enter enters `search`; Escape or `Ctrl+s` enters `scroll`. No text-entry/search implementation. |
| `renametab`, `renamepane` | `Ctrl+c` exits all modes. These modes do not implement renaming; use prefix `r` for the real tab-rename action. |
| `session` | `Ctrl+x` enters `scroll`; otherwise shared controls only, not a session picker. |

`entersearch`, `search`, and `renamepane` have no normal-mode entry shortcut in
this configuration. Several migration modes are placeholders; they must not be
mistaken for working native copy/search/rename features.

### Migrated `tmux` mode

Enter with **Ctrl+B**, not Ctrl+A. These are single keys while the mode is active:

| Key | Behavior |
| --- | --- |
| `[` | Enter migrated `scroll` mode, not native copy mode |
| `Ctrl+b` | Send Ctrl+B to terminal, then **return** |
| `Shift+'` (`"`) / `Shift+5` (`%`) | Split down / right, then **return** |
| `z` / `c` | Zoom pane / new tab, then **return** |
| `,` | Enter placeholder rename-tab mode |
| `p` / `n` | Previous / next tab, then **return** |
| `h/j/k/l` or arrows | Focus corresponding pane, then **return** |
| `o` | Focus next pane; stay in mode |
| `x` | Close pane, then **return** |

## Custom Lua actions and dependencies

| Action | Purpose |
| --- | --- |
| `tmux_minimize_restore` | Current-tab floating minimize/restore/picker logic |
| `tmux_restore_float` | Restore and focus the layer passed as `layer_id`; used by the picker |
| `then_normal` | Queue a client action, then exit all modes |
| `rexessions` | External local-session picker, loaded from `~/projects/rexessions/init.lua` |

Copy mode requires Rex's native `pane.copy_mode.enter` action. The minimize
picker requires Bash, `rex`, and `fzf`. Programs are resolved through the
terminal's shell environment.

Rexessions additionally requires `jq` and Rex Remote Control for CLI-driven app
session switching. It uses an 80%-wide, 75%-high popup with a 55%-wide preview.
Its preview is limited to the newest **200 lines**, independently of native
copy mode. See its [README](../../projects/rexessions/README.md) via
`~/projects/rexessions/README.md` for picker keys and implementation details.

No functional Herdr bindings were migrated (`prefix+Alt+g` is unbound), and the
Ghostty migration contributed no keybindings.

## Check and reload

```sh
rex config check
rex config reload
rex keymap
```

Or press **Ctrl+A Shift+R** to reload. Rex does not automatically watch the file.
`rex keymap --json` shows the loaded configuration bindings and diagnostics;
without a client request it does not validate every action against the app.
App-specific shortcut overrides take precedence over this file, so check those
if a declared shortcut does not work.

## References

- [Configuration and reload](https://www.superlogical.com/rex/docs/customize/config)
- [Keyboard shortcuts and precedence](https://www.superlogical.com/rex/docs/customize/keyboard-shortcuts)
- [Key sequences](https://www.superlogical.com/rex/docs/customize/key-sequences)
- [Exclusive modes and Escape behavior](https://www.superlogical.com/rex/docs/customize/key-modes)
- [Mac actions](https://www.superlogical.com/rex/docs/reference/mac-actions)
- [Capture and retention limit](https://www.superlogical.com/rex/docs/reference/cli#rex-capture)
- [Server API](https://www.superlogical.com/rex/docs/reference/api)
- Installed-version behavior: `rex __internal skill`, `rex capture --help`, and
  `rex api describe session.set_layer_state --json`.
