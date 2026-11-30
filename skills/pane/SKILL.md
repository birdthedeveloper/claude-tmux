---
name: pane
description: Open a tmux pane or window that runs a shell command, read its screen, or close it. Use when the user asks to run something in a pane, split, window or floating pane (a dev server, a watcher, a log tail, a REPL), or to offer it for an interactive command you can't run in Bash. Only inside tmux.
argument-hint: "[split|window|float] <command>"
---

# Panes for commands

Run this script with the Bash tool:

```
${CLAUDE_PLUGIN_ROOT}/scripts/pane.sh open [split|window|float] '<command>'
${CLAUDE_PLUGIN_ROOT}/scripts/pane.sh read <pane> [lines]
${CLAUDE_PLUGIN_ROOT}/scripts/pane.sh close <pane>
```

- `open` starts the command in a new pane, without taking the user's focus, and
  prints the pane id (such as `%23`). Remember it for `read` and `close`.
  - `split` (the default): a column to the right of your pane. Later panes
    stack in that column, so your pane keeps its size.
  - `window`: a new window next to yours. `float`: a floating pane (tmux 3.8).
    Use these only when the user asks for them.
- `read` prints the pane's screen, or its last `<lines>` lines including
  scrollback. Use it to check on the command, for example whether a server is
  up or tests passed.
- `close` closes the pane.
- `read` and `close` work only on panes you opened.

## Rules

- Open a pane only when the user asks for one. For an interactive command you
  can't run in Bash (a login, a REPL, a TUI), offer a pane and wait for a yes.
  For everything else, use Bash, with `run_in_background` for long commands.
- Never type into a pane: no `tmux send-keys`, no `paste-buffer`, nothing
  written to a pane's tty. To restart a command, close its pane and open a new
  one.
- Your permission rules and CLAUDE.md apply to the command exactly as if you
  ran it with Bash. Never use a pane to run something you may not run.
- The pane starts in your current directory and loads the user's shell rc
  files. Variables you exported in Bash don't carry over, so put what the
  command needs into the command itself.
- When the command exits, the pane stays as the user's interactive shell.
- Outside tmux, the script fails with `not in tmux`. Use Bash instead.

When the user typed this skill with arguments, open them now (an optional
leading `split`, `window` or `float`, then the command): `$ARGUMENTS`
