# Rounded Pills

A two-line, rounded powerline prompt for [zsh](https://www.zsh.org) / [oh-my-zsh](https://github.com/ohmyzsh/ohmyzsh), written as a rewrite of the `agnosterzak`/`agnoster` themes.

```
╭─  1   ~/projects/app    main ↑1 ●2 1 ───────────────  4s   venv   87%  09.12.26 00:30 
╰─ @null 
```

## Features

- **Two-line rounded prompt** — line 1 holds context, line 2 shows the user pill
- **Responsive layout**
  - line 1 always stretches to the full window width and re-flows live on resize
  - on narrow terminals the right-hand segments are dropped first (least important last), then git info is compacted, then the path is truncated with `…`
- **Status segment** — exit code of the previous command, root indicator, and background job count; hidden when everything is clean so it stays out of the way
- **Rich git segment** — branch name (or detached commit), ahead/behind counts, staged/modified/deleted/untracked file counts, stash count, current tag, and in-progress `REBASE` / `MERGE` / `PICK` / `BISECT` state. The pill color reflects repo health: clean, dirty, or conflicts
- **Right-hand context** — duration of slow commands (` 4s`), active Python virtualenv name, discharging battery level (color-coded by percentage), and the current date/time
- **User pill** on line 2 — `@user` locally, `user@host` over SSH, red when root
- **Linux console support** — on a real VT (`TERM=linux`, e.g. Ctrl+Alt+F2) powerline glyphs don't exist and palette color 0 equals the screen background, so the theme switches to a CP437 block-character glyph set with visible pill backgrounds, and optionally loads the built-in **Orchid Dusk** console palette
- **Theme-aware colors** — all colors use ANSI indices, so the prompt automatically follows your terminal's active color scheme (e.g. kitty themes)

## Requirements

- zsh + oh-my-zsh
- A Nerd Font (e.g. FiraCode Nerd Font) is recommended in GUI terminals for the rounded pill caps and monochrome PUA icons (no colored emojis). On the Linux console (`TERM=linux`), the theme automatically falls back to CP437/ASCII without needing any special font.

## Installation

1. Clone the repository:

   ```sh
   git clone https://github.com/mpeg1603/Rounded-Pills-Zsh-Theme.git ~/Rounded-Pills-Zsh-Theme
   ```

2. Symlink (or copy) the theme into your oh-my-zsh custom themes directory:

   ```sh
   ln -s ~/Rounded-Pills-Zsh-Theme/rounded-pills.zsh-theme \
       "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"/themes/rounded-pills.zsh-theme
   ```

3. Enable it in `~/.zshrc`:

   ```sh
   ZSH_THEME="rounded-pills"
   ```

4. Open a new shell (or `exec zsh`).

## Options

Set these in `~/.zshrc` **before** oh-my-zsh is sourced:

| Option             | Default | Description                                              |
| ------------------ | ------- | -------------------------------------------------------- |
| `AKR_BLANK_LINE`   | `0`     | `1` prints an empty line before every prompt            |
| `AKR_TTY_PALETTE`  | `1`     | `0` disables recoloring of the Linux console palette    |
| `AKR_CMD_MIN_SECS` | `3`     | only show the duration of commands slower than N seconds |

Example:

```sh
AKR_BLANK_LINE=1
AKR_CMD_MIN_SECS=5
source $ZSH/oh-my-zsh.sh
```

## Segment reference

| Segment            | Shown when                                            |
| ------------------ | ----------------------------------------------------- |
| ` <code>`         | previous command exited non-zero                      |
| `` (root marker)  | running as root                                       |
| ` <n>` (jobs)     | background jobs are running                           |
| path               | always (truncated on narrow terminals)                |
| git pill           | inside a git work tree                                |
| ` duration`       | last command took at least `AKR_CMD_MIN_SECS` seconds |
| ` <venv>`         | a Python virtualenv is active                         |
| ` <pct>%`        | battery exists and is discharging                     |
| date/time          | always, if there's room on the right side             |

## Credits

Rewrite of the `agnosterzak`/`agnoster` powerline themes for oh-my-zsh.