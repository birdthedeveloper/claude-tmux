# claude-tmux

tmux plugin (TPM) that shows Claude Code state per window.

## Rules

- Never type into a terminal automatically. No `tmux send-keys`, no
  `paste-buffer`, no writing to a pane's tty, and no other way of injecting
  input into an existing pane. That input can merge with text the user has
  half-typed, be misread by vim mode, or trigger actions in Claude. Starting a
  new pane or window with a command (`split-window "claude ..."`) is fine.

## Testing gotchas

- In the Bash tool `tmux` is a zsh alias that fails with exit code 127 and no
  message. Use `command tmux`, or put the commands in a bash script.
- The Bash tool runs inside the live tmux. Test on a private server
  (`env -u TMUX -u TMUX_PANE tmux -L <name> ...`) and kill it at the end.
- Call a fake `claude` by absolute path. A stub first in `PATH` is not picked
  up by `zsh -ic`, and the real Claude starts.
- Tests that need an attached client (popup, focus) work with python's
  `pty.fork()` plus `tmux -L ... attach`. `script` with redirected stdin does
  not attach.
- Pass `-t` to the inner `set -p` commands of `if -F`.
- `pane-focus-in` is listed by `show-hooks -gw`, `client-session-changed` by
  `show-hooks -g`. Idempotent hook cleanup must look in both.
- Test plugin installs with `CLAUDE_CONFIG_DIR=<temp dir>`, so the real
  settings stay untouched.
