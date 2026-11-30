#!/usr/bin/env bash
# Panes for Claude; usage: pane.sh open [split|window|float] <command> | read <pane> [lines] | close <pane>
o=@bird_claude_tmux
me=${TMUX_PANE:-}

die() { echo "pane.sh: $*" >&2; exit 1; }
[[ -n ${TMUX:-} && -n $me ]] || die "not in tmux"

# Decision 19: a column right of Claude, later panes split its tallest pane; window and float on request.
open() {
  local where=split cmd shell col act new run
  case ${1:-} in split | window | float) where=$1; shift ;; esac
  cmd="$*"
  [[ -n $cmd ]] || die "no command"
  shell=$(tmux display -p -t "$me" '#{default-shell}')
  shell=${shell:-${SHELL:-/bin/sh}}
  # Like fork.sh: interactive shell for rc files, your shell stays after the command exits (decision 21).
  # shellcheck disable=SC2016
  run=("$shell" -ic 'eval "$1"; exec "$0"' "$shell" "$cmd")
  case $where in
    split)
      col=$(tmux list-panes -t "$me" -F '#{pane_height} #{pane_id}' \
        -f "#{&&:#{==:#{${o}_opened_by},$me},#{!:#{pane_floating_flag}}}" | sort -n | tail -1)
      if [[ -n $col ]]; then
        new=$(tmux split-window -d -P -F '#{pane_id}' -v -t "${col#* }" -c "$PWD" "${run[@]}")
      else
        new=$(tmux split-window -d -P -F '#{pane_id}' -h -l 40% -t "$me" -c "$PWD" "${run[@]}")
      fi
      ;;
    window) new=$(tmux new-window -d -a -P -F '#{pane_id}' -t "$(tmux display -p -t "$me" '#{window_id}')" -c "$PWD" "${run[@]}") ;;
    float)
      # new-pane has no -d, so the same call gives focus back to the window's active pane.
      act=$(tmux list-panes -t "$me" -f '#{pane_active}' -F '#{pane_id}')
      new=$(tmux new-pane -P -F '#{pane_id}' -t "$me" -x 60% -y 60% -c "$PWD" "${run[@]}" \; select-pane -t "$act")
      ;;
  esac
  [[ -n $new ]] || die "tmux could not open the pane"
  tmux set -p -t "$new" "${o}_opened_by" "$me"
  seen "$new" || tmux display-message -t "$new" -d 4000 -l \
    "Claude opened $(printf '%.40s' "${cmd//$'\n'/ }") in $(tmux display -p -t "$new" '#{session_name}:#{window_index}')" 2>/dev/null
  echo "$new"
}

# True if a focused client shows the window of that pane (decision 23).
seen() {
  local win w flags
  win=$(tmux display -p -t "$1" '#{window_id}')
  while read -r w flags; do
    [[ $w == "$win" && $flags == *focused* ]] && return 0
  done < <(tmux list-clients -F '#{window_id} #{client_flags}')
  return 1
}

# Decision 22: read and close only touch panes this Claude opened.
mine() {
  [[ ${1:-} =~ ^%[0-9]+$ ]] || die "not a pane id: ${1:-}"
  [[ $(tmux display -p -t "$1" "#{${o}_opened_by}" 2>/dev/null) == "$me" ]] || die "$1 is not a pane you opened"
}

case ${1:-} in
  open) shift; open "$@" ;;
  read)
    mine "${2:-}"
    if [[ -n ${3:-} ]]; then
      [[ $3 =~ ^[0-9]+$ ]] || die "lines must be a number"
      out=$(tmux capture-pane -p -J -t "$2" -S -)
      tail -n "$3" <<<"$out"
    else
      out=$(tmux capture-pane -p -J -t "$2")
      printf '%s\n' "$out"
    fi
    ;;
  close) mine "${2:-}"; tmux kill-pane -t "$2" ;;
  *) die "usage: pane.sh open [split|window|float] <command> | read <pane> [lines] | close <pane>" ;;
esac
