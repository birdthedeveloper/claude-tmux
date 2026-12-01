#!/usr/bin/env bash
# fzf picker of the Claude panes of all sessions; also called as rows <session|all>, preview <pane>, toggle, scope <session>, esc.
o=@bird_claude_tmux
s=$'\x1f'
printf -v me %q "${BASH_SOURCE[0]}"
# Vim-like keys, unbound while the search input is shown.
keys='j,k,q,i,/'

# One line per Claude pane of all sessions, or of the current one: hidden pane id, tab, session:window.pane, icon, window name, topic.
rows() {
  local idle working needs fin id loc state name topic icon scope=(-s -t "$1")
  [[ $1 == all ]] && scope=(-a)
  IFS=$s read -r idle working needs fin < <(
    tmux display -p "#{${o}_icon_idle}$s#{${o}_icon_working}$s#{${o}_icon_needs_input}$s#{${o}_icon_done}"
  )
  while IFS=$s read -r id loc state name topic; do
    case $state in
      needs-input) icon=$needs ;;
      'done') icon=$fin ;;
      working) icon=$working ;;
      *) icon=$idle ;;
    esac
    printf '%s\t%-12s %s  %-24s %s\n' "$id" "$loc" "$icon" "$name" "$topic"
  done < <(tmux list-panes "${scope[@]}" -f "#{==:#{pane_current_command},#{${o}_process}}" \
    -F "#{pane_id}$s#{session_name}:#{window_index}.#{pane_index}$s#{${o}_state}$s#{window_name}$s#{s/^[^ -~]+ //:pane_title}")
}

# The pane's screen, or all panes of its window while the preview label says window.
preview() {
  local p panes h screen
  if [[ ${FZF_PREVIEW_LABEL:-} == *window* ]]; then
    panes=$(tmux list-panes -t "$1" -F '#{pane_id}')
    # Each pane gets an equal share of the preview: a header plus the bottom of its screen.
    h=$((FZF_PREVIEW_LINES / $(wc -l <<<"$panes") - 1))
    for p in $panes; do
      tmux display -p -t "$p" '──── #{pane_index}: #{pane_current_command}  #{pane_title}'
      # $() drops the blank lines below the last output.
      screen=$(tmux capture-pane -ep -t "$p")
      tail -n "$h" <<<"$screen"
    done
  else
    tmux capture-pane -ep -t "$1"
  fi
}

# ctrl-w: flips the preview label, which tells preview what to show.
toggle() {
  if [[ ${FZF_PREVIEW_LABEL:-} == *window* ]]; then
    echo 'change-preview-label( pane )+refresh-preview'
  else
    echo 'change-preview-label( window )+refresh-preview'
  fi
}

# ctrl-s: flips the list between all sessions and session $1; the list label tells which.
scope() {
  if [[ ${FZF_LIST_LABEL:-} == *all* ]]; then
    echo "change-list-label( this session )+reload($me rows ${1@Q})"
  else
    echo "change-list-label( all sessions )+reload($me rows all)"
  fi
}

# esc: leaves the search for j/k moves, or quits outside it.
esc() {
  if [[ ${FZF_INPUT_STATE:-} == enabled ]]; then
    echo "hide-input+rebind($keys)"
  else
    echo abort
  fi
}

case ${1:-} in
  rows) rows "$2"; exit 0 ;;
  preview) preview "$2"; exit 0 ;;
  toggle) toggle; exit 0 ;;
  scope) scope "$2"; exit 0 ;;
  esc) esc; exit 0 ;;
esac

if ! command -v fzf >/dev/null; then
  tmux display-message "claude-tmux: the picker needs fzf"
  exit 0
fi
# Inside the popup this is the session of the client that opened it.
session=$(tmux display -p '#{session_id}')
header=$'enter: switch   i or /: search   esc: back\nctrl-s: sessions   ctrl-w: pane / window'
pick=$(rows all | fzf --delimiter '\t' --with-nth 2.. --with-shell 'bash -c' --reverse --no-input \
  --header "$header" --list-border --list-label ' all sessions ' \
  --preview "$me preview {1}" --preview-label ' pane ' --preview-window 'right,60%' \
  --bind 'j:down,k:up,q:abort' --bind "i:show-input+unbind($keys)" --bind "/:show-input+unbind($keys)" \
  --bind "esc:transform:$me esc" --bind "ctrl-s:transform:$me scope ${session@Q}" --bind "ctrl-w:transform:$me toggle")
[[ -n $pick ]] && tmux switch-client -t "${pick%%$'\t'*}"
exit 0
