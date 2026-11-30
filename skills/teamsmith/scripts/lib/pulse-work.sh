# Read the existing job lane once. ID-only completion/harvest is ambiguous if
# the ID was started twice, even if only the last .job record is still present.
team_pulse_job_events() {
  awk '
    function value(field) { return substr(field, index(field,"=")+1) }
    function finish(id) { if (id in count && !(id in ended)) ended[id]=$1 }
    $2=="start" && $3~/^id=/ && $4~/^pid=[0-9]+$/ {
      id=value($3); count[id]++; stamp[id]=$1; pid[id]=value($4)
    }
    $2=="wake" && $4~/^ids=/ {
      n=split(value($4), ids, ","); for (i=1; i<=n; i++) finish(ids[i])
    }
    $2~/^settled-with-unharvested=/ && $3~/^jobs=/ {
      n=split(value($3), ids, ",")
      for (i=1; i<=n; i++) if (ids[i]~/:exit-?[0-9]+$/) {
        sub(/:exit-?[0-9]+$/, "", ids[i]); finish(ids[i])
      }
    }
    $2=="wait" && $3~/^id=/ && $4=="outcome=harvested" && (value($3) in count) { harvested[value($3)]=1 }
    END {
      for (id in count) printf "%s\037%s\037%s\037%s\037%s\037%s\n", id, stamp[id], pid[id], count[id], ended[id], harvested[id]+0
    }' "$1"
}

team_pulse_job_is_child() { # Positive ownership for a still-running detached child.
  local pid="$1" parent="$2"
  while [ "$pid" -gt 1 ]; do
    pid="$(team_bg_proc_stat_word "$pid" 1)" || return 1
    [[ "$pid" =~ ^[0-9]+$ ]] || return 1
    [ "$pid" != "$parent" ] || return 0
  done
  return 1
}

team_pulse_job_claim() { # A turn's structured awaiting field binds an ended job to this task.
  local seat="$1" task="$2" branch="$3" job="$4" started="$5" ended="$6" path row head iso key who class id awaiting
  path="$(team_inbox_file "$seat")"
  [ -f "$path" ] && [ -r "$path" ] || return 1
  while IFS= read -r row; do
    head="${row%% :: *}"
    case "$head" in *'[auto·suspended]'*" · branch=$branch · "*" · task=$task tip="*) ;;
      *) continue ;;
    esac
    iso="$(team_notify_line_iso "$row")"
    [ -n "$iso" ] && [[ ! "$iso" < "$started" && ! "$iso" > "$ended" ]] || continue
    key="$(team_notify_line_key "$row")" || continue
    IFS='|' read -r who class id awaiting _ <<< "$key"
    [ "$who/$class/$id" = "$seat/suspended/$task" ] || continue
    case ",${awaiting#A:}," in *",$job,"*) printf '%s\n' "$path"; return 0 ;; esac
  done < "$path"
  return 1
}

team_pulse_jobs() {
  local dir="$TEAM_STATE_DIR/bg" ledger="$TEAM_STATE_DIR/bg.log" events='' row job jobid stamp pid started path id launch log claim end_stamp
  local -A stamps=() pids=() starts=() ends=() harvests=()
  if [ -e "$dir" ] || [ -L "$dir" ]; then
    if ! team_bg_dir_resolve "$dir" >/dev/null || [ ! -d "$dir" ] || [ ! -r "$dir" ] || [ ! -x "$dir" ]; then
      team_pulse_fact D - '' "Cannot read background jobs: $dir"; pulse_jobs_ok=0; return 0
    fi
  fi
  if [ -e "$ledger" ] || [ -L "$ledger" ]; then
    if [ ! -f "$ledger" ] || ! events="$(team_pulse_job_events "$ledger")"; then
      team_pulse_fact D - '' "Cannot read background job events: $ledger"; pulse_jobs_ok=0; return 0
    fi
    local count ended harvested
    while IFS=$'\x1f' read -r jobid stamp pid count ended harvested; do
      [ -n "$jobid" ] || continue
      stamps[$jobid]="$stamp"; pids[$jobid]="$pid"; starts[$jobid]="$count"; ends[$jobid]="$ended"; harvests[$jobid]="$harvested"
      # If a recent run has no identity file, even its originating worktree is unknown.
      if [[ "$jobid" =~ ^[A-Za-z0-9._-]+$ ]] && [ "$harvested" = 0 ] && [ ! -f "$dir/$jobid.job" ]; then
        started="${stamp%%.*}"; started="${started%Z}Z"
        if [ -z "$pulse_launch_iso" ] || [[ ! "$started" < "$pulse_launch_iso" ]]; then
          team_pulse_fact D - '' "Cannot find the background job record: $dir/$jobid.job"; pulse_jobs_ok=0
        fi
      fi
    done <<< "$events"
  fi

  for job in "$dir"/*.job; do
    [ -e "$job" ] || [ -L "$job" ] || continue
    jobid="${job##*/}"; jobid="${jobid%.job}"
    # Do not recheck process identities for jobs already older than any current launch.
    stamp="${stamps[$jobid]:-}"
    started="${stamp%%.*}"; started="${started%Z}Z"
    if [ -n "$pulse_launch_iso" ] && [ -n "$stamp" ] && [[ "$started" < "$pulse_launch_iso" ]]; then continue; fi
    if [ ! -f "$job" ] || [ ! -r "$job" ]; then
      team_pulse_fact D - '' "Cannot read background job record: $job"; pulse_jobs_ok=0; continue
    fi
    if ! path="$(team_bg_record_get "$job" session_cwd)"; then
      # Legacy rows can locate a likely seat, not a session that owns a new result.
      if ! path="$(team_bg_record_get "$job" cwd)"; then
        team_pulse_fact D - '' "Cannot identify the background job owner: $job"; pulse_jobs_ok=0; continue
      fi
      stamp=''
    fi
    # Checkout paths may be spelled through a symlink. Normalise rather than deny them.
    if [ -z "${pulse_worktree[${path:--}]:-}" ] && [ -d "$path" ]; then
      if ! path="$(cd -P "$path" && pwd -P)"; then
        team_pulse_fact D - '' "Cannot resolve the background job owner: $job"; pulse_jobs_ok=0; continue
      fi
    fi
    id="${pulse_worktree[${path:--}]:-}"
    [ -n "$id" ] || continue
    launch="${pulse_launch_time[$id]:-}"
    if [ -n "$stamp" ] && [ -n "$launch" ] && [[ "$started" < "$launch" ]]; then continue; fi
    # No live or recovery decision by path alone. A once-used ID, exact PID in
    # both sources, and a current launch anchor must agree before reading /proc.
    if [ -z "$stamp" ] || [ -z "$launch" ] || [ -z "${pulse_spawn[$id]:-}" ] ||
       [ "${starts[$jobid]:-}" != 1 ] || [ "$(team_bg_record_get "$job" id)" != "$jobid" ] ||
       ! pid="$(team_bg_record_get "$job" pid)" || [ "$pid" != "${pids[$jobid]:-}" ] ||
       ! team_bg_check_record "$jobid" "$dir" || [ "$TEAM_BG_PID" != "$pid" ]; then
      pulse_job_unknown[$id]="Cannot bind background job to the current launch. Source: $job and $ledger."
      continue
    fi
    case "$TEAM_BG_VERDICT" in
      holds)
        if team_pulse_job_is_child "$pid" "${pulse_spawn[$id]}"; then
          pulse_live[$id]="Background job is still running with its owner. Source: $job."
        else
          pulse_job_unknown[$id]="Background job is running, but its launch is unclear. Source: $job."
        fi ;;
      gone)
        [ "${harvests[$jobid]:-}" != 1 ] || continue
        log="$(team_bg_record_get "$job" log)" || log=''
        end_stamp="${ends[$jobid]:-}"
        if [ -n "$end_stamp" ] && [ -f "$log" ] && [ -r "$log" ] && [ "$log" -ef "$dir/$jobid.log" ] &&
           claim="$(team_pulse_job_claim "${pulse_assigned[$id]}" "$id" "${pulse_launch_branch[$id]}" "$jobid" "$stamp" "$end_stamp")"; then
          if [ -n "${pulse_exit[$id]:-}" ]; then
            row="$(printf '%s\n' "${pulse_nonce[$id]}" "$jobid" "$pid" "$TEAM_BG_START" | sha256sum)"
            pulse_job_actions[$id]+="$id: Check the completed background result and recover it if needed. Sources: $log, $ledger, $claim and ${pulse_exit_source[$id]}."$'\x1f'"job:${row%% *}"$'\n'
          else
            pulse_job_unknown[$id]="Completed job still belongs to its original seat unless it is shown to have exited. Source: $log."
          fi
        else
          pulse_job_unknown[$id]="An ended job does not prove who can collect its result. Sources: $job and $ledger."
        fi ;;
    esac
  done
  return 0
}

team_pulse_owner_exit() { # Exact .exit or the dead pane of this dispatch, not a missing process.
  local seat="$1" expected="$2" pid="$3" since="$4" path nonce status fp dead signal when epoch target
  path="$(team_dispatch_exit_file "$seat")"
  if [ -f "$path" ] && [ -r "$path" ] && read -r nonce status < "$path" &&
     [ "$nonce" = "$expected" ] && [[ "$status" =~ ^[0-9]+$ ]]; then
    printf '%s\037%s\n' "$status" "$path"; return 0
  fi
  target="$TEAM_SESSION:$seat"
  fp="$(team_pane_facts "$target")" || return 1 # The pane may have disappeared; no exit proof.
  [ "${fp%% *}" = "$pid" ] || return 1
  IFS='|' read -r dead status signal when <<< "$(team_pane_dead_fields "$target")"
  epoch="$(team_death_epoch "$since")"
  [ "$dead" = 1 ] && [[ "$when" =~ ^[0-9]+$ ]] && [ -n "$epoch" ] && [ "$when" -ge "$epoch" ] || return 1
  if [[ "$status" =~ ^[0-9]+$ ]]; then
    printf '%s\037%s\n' "$status" "tmux $target"
  elif [[ "$signal" =~ ^[1-9][0-9]*$ ]]; then
    printf 'signal-%s\037%s\n' "$signal" "tmux $target"
  else
    return 1
  fi
}

team_pulse_death_sources() {
  # Snapshot the dedicated route's existing evidence once, only if a task may
  # need an interruption action. These records are not receipts of acceptance.
  [ "$pulse_deaths_read" = 0 ] || return 0
  pulse_deaths_read=1
  local dir path key event target data
  dir="$(team_outbox_dir_ro)"; target="$(team_pm_target)"
  path="$(team_death_record_file)"
  if [ -f "$path" ] && [ -r "$path" ] && data="$(awk -F'\t' '$6~/^[0-9]+$/ { print $6 }' "$path")"; then
    while IFS= read -r key; do [ -z "$key" ] || pulse_death_source[$key]="$path"; done <<< "$data"
  fi
  path="$dir/delivered.log"
  if [ -f "$path" ] && [ -r "$path" ] && data="$(tail -n 200 "$path")"; then
    while IFS=$'\t' read -r _ event _; do
      case "$event" in death:*) key="${event#death:}"; [ -z "$key" ] || pulse_death_source[$key]="$path" ;; esac
    done <<< "$data"
  fi
  for path in "$dir"/*.msg "$dir"/held/*.msg; do
    [ -f "$path" ] && [ -r "$path" ] || continue # A concurrent drain may already have moved this entry.
    if key="$(team_outbox_header "$path" dedup)" && [[ "$key" == death:?* ]] &&
       [ "$(team_outbox_header "$path" target)" = "$target" ]; then
      pulse_death_source[${key#death:}]="$path"
    fi
  done
  return 0
}

team_pulse_interruption() { # The dedicated death path is the producer for this fact.
  local id="$1" seat="${pulse_assigned[$1]:-}" status="${pulse_exit[$1]:-}" source anchor
  [ -n "$seat" ] && [ -n "$status" ] && [ "$status" != 0 ] || return 0
  source="${pulse_exit_source[$id]}"
  case "$status" in
    130|143|signal-2|signal-15)
      team_pulse_fact S "$id" '' "$id: The worker stopped; the exit does not distinguish an interruption from a requested stop. Source: $source."
      return 0 ;;
  esac
  # An exit bound to this nonce proves interruption. The dedicated reader
  # supplies a death identity where available; lack of a receipt is not proof
  # that its producer did not enqueue or attempt delivery.
  if team_death_evidence "$seat" && [ "$TEAM_DEATH_ANCHOR" = "nonce:${pulse_nonce[$id]}" ]; then
    anchor="$(team_death_identity "$seat" "$TEAM_DEATH_CAT" "$TEAM_DEATH_ANCHOR")"
    team_pulse_death_sources
    if [ -n "${pulse_death_source[$anchor]:-}" ]; then source="$source and ${pulse_death_source[$anchor]} (death:$anchor)"; fi
  fi
  team_pulse_fact M "$id" '' "$id: The worker stopped before a report was committed. Decide how to continue. Source: $source."
}
