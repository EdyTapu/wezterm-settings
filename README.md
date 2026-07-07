# wezterm-settings

A rose-pine-moon terminal setup for WezTerm where **tmux owns the tabs**.
The window is translucent and blurred, the tab strip is drawn by tmux at the top of the screen (gold rectangle = active tab), and the usual Mac tab shortcuts (Cmd+T, Cmd+W, Cmd+1-9) drive tmux windows instead of WezTerm tabs.

## What's inside

| File | Goes to | What it does |
|---|---|---|
| `wezterm.lua` | `~/.wezterm.lua` | Blur + transparency, rose-pine tab bar, boots straight into a shared tmux session, rebinds the tab keys to tmux |
| `tmux.conf` | `~/.tmux.conf` | Transparent top status bar that acts as the tab strip, gold active tab, window renumbering, no-confirm window/pane kill |
| `starship.toml` | `~/.config/starship.toml` | Minimal two-line prompt: `folder branch` then a `›` |

## Requirements

- [WezTerm](https://wezterm.org)
- tmux (`brew install tmux`)
- [Starship](https://starship.rs) (`brew install starship`, then add `eval "$(starship init zsh)"` to `~/.zshrc`)
- [Hack Nerd Font](https://www.nerdfonts.com) (`brew install --cask font-hack-nerd-font`)

## Install

```sh
cp wezterm.lua ~/.wezterm.lua
cp tmux.conf ~/.tmux.conf
mkdir -p ~/.config && cp starship.toml ~/.config/starship.toml
```

Then start WezTerm.
It attaches to (or creates) a single tmux session called `main`, and tmux draws the tabs.
If tmux was already running, reload the config with `tmux source-file ~/.tmux.conf`.

## Keys

| Key | Action |
|---|---|
| `Cmd+T` | New tab (tmux window) |
| `Cmd+W` | Close tab, no confirmation |
| `Cmd+1..9` | Jump to tab N |
| `Cmd+Shift+←/→` | Previous / next tab |
| `Ctrl-b` then `x` | Kill pane, no confirmation |

## How it works

WezTerm hides its own tab bar while only one real tab is open and launches `tmux new-session -A -s main` as the shell.
"Tabs" are tmux windows: the keybindings send the tmux prefix (`Ctrl-b`) plus the matching tmux key into the pane, so they always act on the session you are looking at.
On a pane that is not running tmux (for example an SSH tab), the same keys fall back to WezTerm's native tab actions.

Because the tmux status bar has `bg=default`, the WezTerm blur shows through behind the tab strip.
The second, empty status line is just a spacer between the tabs and your shell.
`renumber-windows on` keeps the tab numbers packed 1, 2, 3... when you close tabs in the middle.
