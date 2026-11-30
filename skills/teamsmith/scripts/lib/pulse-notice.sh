# Ordinary running-PM notices only. This lock does not cover the Outbox drain,
# direct delivery, Standby writes, scheduled Reminders or PM recovery.
team_pulse_running_identity() { # <team_pm_state output> <target>
  local st="$1" target="$2" pid pane start
  [[ "$st" == running:* ]] || return 1
  pid="${st#running:}"
  if ! [[ "$pid" =~ ^[0-9]+$ ]]; then pid="$(team_pm_pane_agent_pid "$target")" || return 1; fi
  start="$(team_bg_start_of "$pid")" || return 1
  pane="$(team_tmux display-message -p -t "$target" '#{pane_id}')" || return 1
  [ -n "$start" ] && [ -n "$pane" ] || return 1
  printf '%s %s %s\n' "$pane" "$pid" "$start"
}

team_pulse_snapshot_read() {
  local file="$1" line id key epoch disposition mark ended=0
  if [ ! -e "$file" ] && [ ! -L "$file" ]; then return 0; fi
  [ -f "$file" ] || return 1
  {
    IFS= read -r line || return 1
    if [[ "$line" =~ ^[0-9]+\ ([0-9]+|pending:v1:[a-z,]+)$ ]]; then
      # An intact legacy timestamp/signature does not prove any particular attempt.
      if IFS= read -r line || [ -n "$line" ]; then return 1; fi
      return 0
    fi
    [ "$line" = pulse-actions-v1 ] || return 1
    while IFS= read -r line; do
      [ "$ended" = 0 ] || return 1
      if [ "$line" = end ]; then ended=1; continue; fi
      IFS=$'\t' read -r id key epoch disposition <<< "$line"
      team_task_token_ok "$id" && [[ "$key" =~ ^(ready:[a-z]+|review:[a-z]+:[0-9a-f]{64}:(PASS|FAIL|TIMEOUT)|job:[0-9a-f]{64})$ ]] || return 1
      [[ "$epoch" =~ ^(0|[1-9][0-9]{0,11})$ ]] || return 1
      case "$disposition" in retry|uncertain|queued|held|watched|delivered) ;; *) return 1 ;; esac
      mark="$id/$key"
      [ -z "${attempt_state[$mark]+x}" ] || return 1
      attempt_state[$mark]="$disposition"; attempt_time[$mark]="$epoch"
    done
    [ "$ended" = 1 ] && [ -z "$line" ]
  } < "$file"
}

team_pulse_snapshot_write() {
  local file="$1" tmp mark
  tmp="$(mktemp -- "${file}.XXXXXX")" || return 1
  if {
    printf 'pulse-actions-v1\n' &&
      for mark in "${!attempt_state[@]}"; do
        printf '%s\t%s\t%s\t%s\n' "${mark%%/*}" "${mark#*/}" "${attempt_time[$mark]}" "${attempt_state[$mark]}"
      done | LC_ALL=C sort &&
      printf 'end\n'
  } > "$tmp" && sync -- "$tmp" && mv -fT -- "$tmp" "$file"; then
    sync -- "${file%/*}"
  else
    rm -f -- "$tmp"
    return 1
  fi
}

team_pulse_nudge_locked() {
  local before="$1" target="$2" file="$TEAM_STATE_DIR/watchdog.nudge"
  local facts kind id key line mark now epoch state standby identity st payload='' msg outcome=uncertain rc=0 changed=0 rendered
  local -A attempt_state=() attempt_time=() terminal=() current_content=()
  local -a selected=()
  if ! team_pulse_snapshot_read "$file"; then
    team_wlog "Cannot read ordinary reminder state: $file. No notice sent."; return 0
  fi
  # A caller may have waited behind another tick. Discard any facts read before
  # taking the lock, but keep this tick's single scan epoch.
  team_scan_invalidate
  if ! facts="$(team_pulse_actions)"; then
    team_wlog 'Cannot read current PM actions. No notice sent.'; return 0
  fi
  now="$(date +%s)"
  while IFS=$'\x1f' read -r kind id key line; do
    case "$kind" in
      D) team_wlog "$line" ;;
      T) terminal[$id]=1 ;;
      R) current_content[$id]="$key" ;;
      A)
        [ -z "${terminal[$id]:-}" ] || continue
        mark="$id/$key"
        state="${attempt_state[$mark]:-}"
        epoch="${attempt_time[$mark]:-0}"
        if [ -z "$state" ] || { [ "$state" = retry ] && [ "$((now - epoch))" -ge "$TEAM_PULSE_NUDGE_GAP" ]; }; then
          selected+=("$mark")
          payload+="${payload:+$'\n'}$kind"$'\x1f'"$id"$'\x1f'"$key"$'\x1f'"$line"
        elif [ "$state" = uncertain ]; then
          team_wlog "$id: Previous ordinary attempt has no confirmed outcome. Not repeating it."
        fi ;;
    esac
  done <<< "$facts"
  for mark in "${!attempt_state[@]}"; do
    id="${mark%%/*}"; key="${mark#*/}"
    if [ -n "${terminal[$id]:-}" ] ||
       { [[ "$key" == review:* ]] && [ -n "${current_content[$id]:-}" ] && [[ "$key" != *":${current_content[$id]}:"* ]]; }; then
      unset 'attempt_state[$mark]' 'attempt_time[$mark]'; changed=1
    fi
  done
  if [ "${#selected[@]}" = 0 ] && [ "$changed" = 0 ]; then return 0; fi
  if [ "${#selected[@]}" != 0 ]; then
    # Capture any source diagnostic in the patrol log, outside the payload.
    rendered="$(team_pulse_action_lines <<< "$payload" 2> >(while IFS= read -r line; do team_wlog "$line" >&2; done))"
    msg=$'[pulse] New work for the PM\n'"$rendered"$'\n'"Details: $TEAM_CLI digest"
  fi
  st="$(team_pm_state)"
  if ! identity="$(team_pulse_running_identity "$st" "$target")" || [ "$before" != "$identity" ]; then
    team_wlog 'Running PM changed before the ordinary notice. No notice sent.'; return 0
  fi
  if ! standby="$(team_authority_cli standby-read --print on)"; then
    team_wlog 'Cannot read Standby before the ordinary notice. No notice sent.'; return 0
  fi
  case "$standby" in
    false) ;;
    true) team_wlog 'Standby is on. Ordinary PM actions remain in digest.'; return 0 ;;
    *) team_wlog 'Invalid Standby state. No ordinary notice sent.'; return 0 ;;
  esac
  # A reservation without a recorded outcome is deliberately not retryable.
  for mark in "${selected[@]}"; do attempt_time[$mark]="$now"; attempt_state[$mark]=uncertain; done
  if ! team_pulse_snapshot_write "$file"; then
    team_wlog "Cannot reserve ordinary notice in $file. No notice sent."; return 0
  fi
  [ "${#selected[@]}" != 0 ] || return 0
  if ! printf '%s %s\n' "$(team_timestamp)" "${msg//$'\n'/ | }" >> "$TEAM_STATE_DIR/nudges.log"; then
    team_wlog 'Cannot record the reserved ordinary notice. No notice sent.'; return 0
  fi
  TEAM_SEND_OUTCOME=''; TEAM_SEND_PRE_HANDOFF=''
  team_send_guarded "$target" "$msg" nudge --from pulse || rc=$?
  case "$TEAM_SEND_OUTCOME" in
    queued|held|watched|delivered) outcome="$TEAM_SEND_OUTCOME" ;;
    offline)
      case "$TEAM_SEND_PRE_HANDOFF" in SHELL|NOPANE) outcome=retry ;; esac ;;
  esac
  for mark in "${selected[@]}"; do attempt_state[$mark]="$outcome"; done
  if ! team_pulse_snapshot_write "$file"; then
    team_wlog "Cannot record ordinary notice outcome in $file. Not repeating the reservation."; return 0
  fi
  team_wlog "Ordinary notice prepared: $outcome (guarded result ${TEAM_SEND_OUTCOME:-missing}, exit $rc)."
  printf '%s\n' "$msg"
}

team_pulse_nudge_running() (
  local target before lockfd lock="$TEAM_STATE_DIR/watchdog.nudge.lock"
  target="$(team_pm_target)"
  if ! before="$(team_pulse_running_identity "$1" "$target")"; then
    team_wlog 'Cannot identify the running PM for an ordinary notice. No notice sent.'; return 0
  fi
  if ! exec {lockfd}>> "$lock" || ! flock -w 10 "$lockfd"; then
    team_wlog "Cannot lock ordinary reminder state: $lock. No notice sent."; return 0
  fi
  team_pulse_nudge_locked "$before" "$target"
)
