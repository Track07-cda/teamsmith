# Shared read-only view for digest and running-PM patrol. Output uses unit separators
# so task titles and source paths do not become record delimiters.
. "${BASH_SOURCE[0]%/*}/pulse-work.sh"

team_pulse_fact() { printf '%s\037%s\037%s\037%s\n' "$1" "$2" "$3" "$4"; }

# Read only the front matter, not commands or decisions quoted in the brief body.
# Refuse ambiguous fields instead of using the first of conflicting declarations.
team_pulse_brief() {
  awk '
    NR==1 {
      if ($0=="---") close_line="---"
      else if ($0 ~ /^# /) legacy=1
      else exit 1
      next
    }
    legacy && close_line=="" {
      if ($0=="") next
      if ($0!="```") exit 1
      close_line="```"; next
    }
    $0==close_line { ended=1; exit }
    /^(id|task|agent|phase|change|branch|deps):/ {
      k=$0; sub(/:.*/, "", k); if (k=="task" && legacy) k="id"
      if (k in v) { bad=1; exit }
      s=$0; sub(/^[^:]*:[[:space:]]*/, "", s); sub(/[[:space:]]+#.*/, "", s)
      sub(/[[:space:]]+$/, "", s); v[k]=s
    }
    END {
      if (bad || !ended) exit 1
      printf "%s\037%s\037%s\037%s\037%s\037%s\n", v["id"], v["agent"], v["phase"], v["change"], v["branch"], v["deps"]
    }' "$1"
}

team_pulse_git_commit() {
  git -C "$TEAM_MAIN_ROOT" rev-parse --verify --quiet --end-of-options "$1^{commit}"
}

team_pulse_task_tip() {
  local id="$1" branch="${pulse_branch[$1]:-}" brief_branch="${pulse_brief_branch[$1]:-}" prefix="${TEAM_TASK_BRANCH_PREFIX:-task}"
  case "$branch" in ''|-|—) branch="$brief_branch" ;; esac
  case "$branch" in ''|-|—) team__resolve_branch "$id" || return $?; branch="$_R" ;; esac
  case "$branch" in "$prefix/$id"|"$prefix/$id-"*) ;; *) return 2 ;; esac
  case "$brief_branch" in ''|-|—|"$branch") ;; *) return 2 ;; esac
  team__branch_tip "$branch"
  [ -n "$_R" ] || return 1
  printf '%s\n' "$_R"
}

# Compare the assessed tree, not an author's or verifier's moving HEAD. Keep executable
# mode, object type and object ID. Only known receipt/report paths are ignored; Task
# briefs, BOARD, config, specs and tests can change what was assessed.
team_pulse_content() {
  git -C "$TEAM_MAIN_ROOT" ls-tree -r --full-tree -z "$1" | (
    while IFS= read -r -d '' entry; do
      case "${entry#*$'\t'}" in
        "$TEAM_DOCS_DIR"/reports/*|"$TEAM_DOCS_DIR"/reviews/*|"$TEAM_DOCS_DIR"/inbox/*|"$TEAM_DOCS_DIR"/threads/*) ;;
        *) printf '%s\0' "$entry" ;;
      esac
    done
  ) | sha256sum | awk '{ print $1 }'
}

team_pulse_review_read() { # Parsed native header; the quoted author report is not evidence.
  local id="$1" record="$2"
  awk -v subject="$id" '
    NR==1 { native=($0=="# " subject " · 独立复验"); next }
    /^## / && $0!="## 复验方式" { exit }
    /^时间: / {
      split($0, b, "`"); head=b[4]
      split($0, c, /\*\*/); verdict=c[2]; clean=(c[3]=="")
    }
    /^- 实际执行者：`/ { split($0,b,"`"); executor=b[2] }
    /^- 门禁：ran（判定 / { ran=($0=="- 门禁：ran（判定 " verdict "）") }
    /^- 输出：`/ { split($0,b,"`"); output_path=b[2] }
    /^- checkout clean：/ { checkout=1 }
    END {
      if (!native || !clean || !checkout || !ran || executor=="" || output_path=="" || head !~ /^[0-9a-f]+$/ || length(head)!=9 || verdict !~ /^(PASS|FAIL|TIMEOUT)$/) exit 1
      printf "%s\037%s\037%s\037%s\n", head, verdict, executor, output_path
    }' "$record"
}

team_pulse_review() {
  local id="$1" tip="$2" report="$3" path fields head result executor log oid content current v linked=''
  path="$(team_review_record_path "$id")"
  if [ ! -e "$path" ] && [ ! -L "$path" ]; then
    [ -z "$report" ] || team_pulse_fact S "$id" '' "$id: Committed report; handoff not established. Source: $report at $tip."
    return 0
  fi
  if [ ! -f "$path" ] || [ ! -r "$path" ]; then
    team_pulse_fact D "$id" '' "Cannot read review record: $path"; return 0
  fi
  if ! fields="$(team_pulse_review_read "$id" "$path")"; then
    team_pulse_fact S "$id" '' "$id: Review record does not establish a clean, completed run. Source: $path."
    return 0
  fi
  IFS=$'\x1f' read -r head result executor log <<< "$fields"
  if ! oid="$(team_pulse_git_commit "$head")" || ! content="$(team_pulse_content "$oid")"; then
    team_pulse_fact D "$id" '' "Cannot resolve assessed contents for $id at $head. Source: $path"; return 0
  fi
  if [ -n "$tip" ] && [ "$tip" != "$oid" ]; then
    if ! current="$(team_pulse_content "$tip")"; then
      team_pulse_fact D "$id" '' "Cannot read current contents for $id at $tip."; return 0
    fi
    if [ "$current" != "$content" ]; then
      # The changed branch is not a handoff. A protected-branch target is also
      # not automatically a merged-stage run for this subject.
      team_pulse_fact S "$id" '' "$id: Branch changed to $tip; last reviewed at $oid. Sources: ${report:+$report at $tip; }$path."
      return 0
    fi
  fi
  if [ "$log" != "$TEAM_DOCS_DIR/reviews/$id-verify.log" ] || [ ! -f "$TEAM_MAIN_ROOT/$log" ] || [ ! -r "$TEAM_MAIN_ROOT/$log" ]; then
    team_pulse_fact D "$id" '' "Cannot read review output for $id: $log"; return 0
  fi
  for v in $pulse_ids; do
    [ "${pulse_phase[$v]:-}" = verify ] && [ "${pulse_author[$v]:-}" = "$executor" ] || continue
    case "${pulse_state[$v]:-}" in ''|closed|dropped) continue ;; esac
    if team_pulse_has_dep "${pulse_brief_deps[$v]:-}" "$id" || {
      [ -n "${pulse_change[$id]:-}" ] && [ "${pulse_change[$v]:-}" = "${pulse_change[$id]}" ] &&
      [ "${pulse_subjects[${pulse_change[$id]}]:-0}" = 1 ];
    }; then
      [ -z "$linked" ] || { linked=''; break; }
      linked="$v"
    fi
  done
  if [ -z "$tip" ] || [ -z "$linked" ] || [ -z "${pulse_author[$id]:-}" ] || [ "$executor" = "${pulse_author[$id]}" ]; then
    team_pulse_fact S "$id" '' "$id: $result at $oid; cannot link the run to an independent verification task. Source: $path."
    return 0
  fi
  # The named executor and linked task identify the native run. A report on the
  # verifier's branch can be for an older revision; it proves no handoff here.
  # Neither a verifier's own turn stamp nor a manual mention names this assessed
  # fact; no direct producer of this result is identified by those records.
  team_pulse_fact R "$id" "$content" ''
  team_pulse_fact A "$id" "review:${pulse_phase[$id]:-task}:$content:$result" \
    "$id: Review result $result at $oid. Check the review result. Source: $path."
}

team_pulse_deps() { # Normalize the existing comma/space-delimited dependency field.
  local value="${1//,/ }" dep
  local -a words=()
  read -ra words <<< "$value"
  for dep in "${words[@]}"; do
    case "$dep" in -|—) ;; *) printf '%s\n' "$dep" ;; esac
  done | LC_ALL=C sort -u
}

team_pulse_has_dep() {
  local deps=" ${1//,/ } "
  [[ "$deps" == *" $2 "* ]]
}

team_pulse_phase_ready() {
  local id="$1" phase="${pulse_phase[$1]:-}" change="${pulse_change[$1]:-}"
  case "$phase" in
    ''|explore|propose) return 0 ;;
    apply|verify) [ -n "$change" ] && [ "$(team_proposal_verdict "$change")" = ACCEPTED ] ;;
    # Closure/confirmation is not inferred from completed dependencies.
    archive|*) return 1 ;;
  esac
}

team_pulse_actions() {
  local board="$TEAM_DOCS_ABS/BOARD.md" id st brief fields bid owner phase change branch deps bdeps dep seat
  local view agentcol branchcol depscol row pending nonce pid status wt configured assigned_branch
  local pulse_ids='' pulse_jobs_ok=1 pulse_launch_iso='' pulse_deaths_read=0
  local -A pulse_row=() pulse_state=() pulse_duplicate=() pulse_author=() pulse_phase=() pulse_change=() pulse_branch=() pulse_subjects=() \
    pulse_brief_deps=() pulse_brief_branch=() pulse_brief_path=() pulse_block=() pulse_live=() pulse_worktree=() pulse_seat=() \
    pulse_assigned=() pulse_assigned_count=() pulse_spawn=() pulse_nonce=() pulse_exit=() pulse_exit_source=() \
    pulse_launch_time=() pulse_launch_branch=() pulse_job_unknown=() pulse_job_actions=() pulse_pending=() pulse_death_source=()
  if ! view="$(_team_board_task_view)"; then
    team_pulse_fact D - '' "Cannot read task rows: $board"; return 0
  fi
  [ -n "$view" ] || return 0  # Missing board.
  {
    read -r _  # Pending counts; actions use the ordered physical rows below.
    if ! read -r _ _ agentcol branchcol depscol _; then
      team_pulse_fact D - '' "Cannot read task rows: $board"; return 0
    fi
    while IFS=$'\x1f' read -r id st row; do
      team_task_token_ok "$id" || continue
      case "$st" in todo|wip|review|blocked|done|closed|dropped) ;; *) continue ;; esac
      if [ -n "${pulse_state[$id]+x}" ]; then pulse_duplicate[$id]=1; continue; fi
      pulse_state[$id]="$st"; pulse_row[$id]="$row"; pulse_ids+=" $id"
    done
  } <<< "$view"

  for id in $pulse_ids; do
    st="${pulse_state[$id]}"
    if [ -n "${pulse_duplicate[$id]:-}" ]; then
      team_pulse_fact D "$id" '' "$id: More than one task row. Source: $board"; continue
    fi
    case "$st" in
      closed|dropped) team_pulse_fact T "$id" '' ''; continue ;;
      done) team_pulse_fact T "$id" '' '' ;;
    esac
    brief="$(team_task_briefs "$id")"
    if [ -z "$brief" ] || [[ "$brief" == *$'\n'* ]] || [ ! -r "$brief" ] || ! fields="$(team_pulse_brief "$brief")"; then
      [ "$st" = done ] || team_pulse_fact D "$id" '' "$id: Cannot identify one readable task brief. Source: $TEAM_DOCS_ABS/tasks/"
      continue
    fi
    IFS=$'\x1f' read -r bid owner phase change branch deps <<< "$fields"
    phase="${phase#opsx-}"
    [ "$st" != done ] || [ "$phase" = verify ] || continue
    row="${pulse_row[$id]}"
    if [ "$agentcol" != 0 ]; then
      seat="$(team_board_field "$row" agent "$agentcol")"
      case "$seat" in ''|-|—) ;; *)
        if [ -n "$owner" ] && [ "$seat" != "$owner" ]; then
          team_pulse_fact D "$id" '' "$id: Task owner disagrees with the board. Source: $brief"; continue
        fi
        owner="$seat" ;;
      esac
    fi
    if [ "$bid" != "$id" ]; then
      team_pulse_fact D "$id" '' "$id: Task ID disagrees with the brief. Source: $brief"; continue
    fi
    case "$change" in -|—) change='' ;; esac
    case "$phase" in -|—) phase='' ;; esac
    pulse_author[$id]="$owner"; pulse_phase[$id]="$phase"; pulse_change[$id]="$change"
    pulse_brief_branch[$id]="$branch"; pulse_brief_deps[$id]="$deps"; pulse_brief_path[$id]="$brief"
    if [ "$branchcol" != 0 ]; then pulse_branch[$id]="$(team_board_field "$row" branch "$branchcol")"; fi
    if [ -n "$change" ] && [ "$phase" = apply ]; then
      pulse_subjects[$change]=$(( ${pulse_subjects[$change]:-0} + 1 ))
    fi
  done

  for seat in $(team_agents); do
    pending="$TEAM_STATE_DIR/$seat.pending"
    if [ -e "$pending" ] || [ -L "$pending" ]; then
      if team_assignment_load "$seat" "$pending"; then
        pulse_pending[${TEAM_ASSIGN[task]}]=1
        pulse_block[${TEAM_ASSIGN[task]}]="Launch still has a pending record for $seat. Source: $pending."
      else
        pulse_seat[$seat]="Cannot bind the pending launch for $seat. Source: $pending."
      fi
    fi
    if team_assignment_load "$seat"; then
      id="${TEAM_ASSIGN[task]}"
      pulse_assigned_count[$id]=$(( ${pulse_assigned_count[$id]:-0} + 1 ))
      pulse_block[$id]="Assignment recorded for $seat. Source: $TEAM_STATE_DIR/$seat.env."
      wt="${TEAM_ASSIGN[worktree]}"; assigned_branch="${TEAM_ASSIGN[branch]}"
      configured="$(team_agent_worktree "$seat")"
      if [ "$configured" != "$wt" ] && [ -d "$configured" ]; then configured="$(cd -P "$configured" && pwd -P)"; fi
      [ "$configured" = "$wt" ] || continue
      pulse_worktree[$wt]="$id"
      brief="${pulse_brief_path[$id]:-}"
      [ "$seat" = "${pulse_author[$id]:-}" ] && [ "$brief" -ef "${TEAM_ASSIGN[taskfile]}" ] || continue
      team__worktree_branch "$wt"
      if [ "$_R" != "$assigned_branch" ]; then
        pulse_block[$id]="Cannot confirm the current assignment branch for $seat. Source: $wt."
        continue
      fi
      branch="${pulse_branch[$id]:-}"
      case "$branch" in ''|-|—) ;; "$assigned_branch") ;; *) continue ;; esac
      branch="${pulse_brief_branch[$id]:-}"
      case "$branch" in ''|-|—) ;; "$assigned_branch") ;; *) continue ;; esac
      [ -z "${pulse_pending[$id]:-}" ] && [ ! -e "$pending" ] && [ ! -L "$pending" ] || continue
      if [ -r "$(team_dispatch_spawn_file "$seat")" ] &&
         read -r nonce pid < "$(team_dispatch_spawn_file "$seat")" && [ "$nonce" = "${TEAM_ASSIGN[launch_nonce]}" ] && [[ "$pid" =~ ^[1-9][0-9]*$ ]]; then
        pulse_spawn[$id]="$pid"; pulse_nonce[$id]="$nonce"; pulse_assigned[$id]="$seat"
        pulse_launch_time[$id]="${TEAM_ASSIGN[started]}"; pulse_launch_branch[$id]="$assigned_branch"
        if [ -z "$pulse_launch_iso" ] || [[ "${TEAM_ASSIGN[started]}" < "$pulse_launch_iso" ]]; then pulse_launch_iso="${TEAM_ASSIGN[started]}"; fi
        if status="$(team_pulse_owner_exit "$seat" "$nonce" "$pid" "${TEAM_ASSIGN[started]}")"; then
          pulse_exit[$id]="${status%%$'\x1f'*}"; pulse_exit_source[$id]="${status#*$'\x1f'}"
        elif team_assignment_running_proof "$seat"; then
          pulse_live[$id]="Work stays with $seat. Source: $TEAM_STATE_DIR/$seat.env."
        fi
      fi
    elif team_assignment_record_present "$seat"; then
      id="$(team_state_get "$seat" task '')"
      if [ -n "$id" ]; then
        pulse_block[$id]="Cannot bind the current assignment for $seat. Source: $TEAM_STATE_DIR/$seat.env."
      else
        pulse_seat[$seat]="Cannot bind the current assignment for $seat. Source: $TEAM_STATE_DIR/$seat.env."
      fi
    fi
  done
  team_pulse_jobs

  local tip report dep_ok source tip_rc report_rc report_known line key
  for id in $pulse_ids; do
    st="${pulse_state[$id]}"
    case "$st" in done|closed|dropped) continue ;; esac
    [ -n "${pulse_phase[$id]+x}" ] || continue
    phase="${pulse_phase[$id]}"; owner="${pulse_author[$id]}"
    source="$TEAM_CLI status $id"
    tip=''; report=''; report_known=0
    if [ "$st" != todo ] || [ "${TEAM_PULSE_PENDING_BOARD:-0}" = 1 ]; then
      # It is normal for an undispatched task not to have a branch yet.
      tip_rc=0
      tip="$(team_pulse_task_tip "$id")" || tip_rc=$?
      if [ "$tip_rc" = 2 ]; then
        team_pulse_fact D "$id" '' "$id: Task branch is ambiguous. Source: $source."; continue
      elif [ "$tip_rc" = 0 ]; then
        report_rc=0; report="$(team_committed_report "$id" "$tip" strict)" || report_rc=$?
        if [ "$report_rc" = 2 ]; then
          team_pulse_fact D "$id" '' "$id: Cannot check for a committed report at $tip. Source: $source."
        else
          report_known=1
        fi
      fi
    fi
    if [ "$phase" != verify ] && { [ "$st" != todo ] || [ -n "$report" ]; }; then
      team_pulse_review "$id" "$tip" "$report"
    fi
    if [ -n "${pulse_live[$id]:-}" ]; then
      team_pulse_fact S "$id" '' "$id: ${pulse_live[$id]}"; continue
    fi
    if [ -n "${pulse_job_unknown[$id]:-}" ]; then
      team_pulse_fact S "$id" '' "$id: ${pulse_job_unknown[$id]}"
    fi
    if [ "$pulse_jobs_ok" = 1 ] && [ -z "${pulse_seat[${owner:--}]:-}" ] &&
       [ -z "${pulse_pending[$id]:-}" ] && [ "${pulse_assigned_count[$id]:-0}" = 1 ]; then
      while IFS=$'\x1f' read -r line key; do
        [ -n "$key" ] || continue
        team_pulse_fact A "$id" "$key" "$line"
      done <<< "${pulse_job_actions[$id]:-}"
      if [ "$report_known" = 1 ] && [ -z "$report" ] && [ -z "${pulse_job_unknown[$id]:-}" ] && [ -z "${pulse_job_actions[$id]:-}" ]; then
        team_pulse_interruption "$id"
      fi
    fi
    if [ -n "${pulse_block[$id]:-}" ] || [ -n "${pulse_seat[${owner:--}]:-}" ]; then
      team_pulse_fact S "$id" '' "$id: ${pulse_block[$id]:-${pulse_seat[${owner:--}]}}"; continue
    fi
    if [ "$st" = todo ] && [ "${TEAM_PULSE_PENDING_BOARD:-0}" = 1 ] && [ "$pulse_jobs_ok" = 1 ] &&
       [ -z "$report" ] && { [ -z "$tip" ] || [ "$report_known" = 1 ]; }; then
      bdeps="${pulse_brief_deps[$id]}"
      if [ "$depscol" != 0 ]; then
        deps="$(team_board_field "${pulse_row[$id]}" deps "$depscol")"
        if [ "$(team_pulse_deps "$bdeps")" != "$(team_pulse_deps "$deps")" ]; then
          team_pulse_fact D "$id" '' "$id: Prerequisites disagree. Source: $source."; continue
        fi
      fi
      dep_ok=1
      while IFS= read -r dep; do
        [ -n "$dep" ] || continue
        case "${pulse_state[$dep]:-}" in done|closed) ;; *) dep_ok=0 ;; esac
        [ -z "${pulse_duplicate[$dep]:-}" ] || dep_ok=0
      done < <(team_pulse_deps "$bdeps")
      # A linked verify todo is owned by its verification route; never turn
      # an existing review arrangement into an ordinary assignment suggestion.
      if [ "$phase" != verify ] && [ "$dep_ok" = 1 ] && team_pulse_phase_ready "$id"; then
        team_pulse_fact A "$id" "ready:${phase:-task}" "$id: Prerequisites are complete. Assign the task. Source: $source."
      fi
    elif [ "$st" = blocked ] || [ "$st" = wip ]; then
      team_pulse_fact S "$id" '' "$id: Board status is $st; no PM step is established. Source: $source."
    fi
  done
}

team_pulse_priority() { # eligible IDs only, in board order; same exact sorter as team board ls
  local id rows='' result
  for id in "$@"; do rows+="${rows:+,}{\"id\":\"$id\",\"state\":\"\",\"title\":\"\"}"; done
  if result="$(team_board_labels_run list 0 '' 1 <<< "[$rows]")"; then
    printf '%s\n' "$result" | cut -f1
  else
    printf 'Cannot read task priority: %s/task-labels.tsv. Using board order.\n' "$TEAM_DOCS_ABS" >&2
    printf '%s\n' "$@"
  fi
}

team_pulse_digest_line() { # <fact id|-> <text>; keep links and commands verbatim.
  local suffix=''
  [ "$1" = - ] || suffix="$(team_task_name_suffix "$1")"
  printf '%s%s\n' "$2" "$suffix"
}

team_pulse_action_lines() {
  local kind id key line
  local -a ids=()
  local -A lines=()
  while IFS=$'\x1f' read -r kind id key line; do
    case "$kind" in A|M) ;; *) continue ;; esac
    if [ "${1:-}" = --digest ]; then line="$(team_pulse_digest_line "$id" "$line")"; fi
    [ -n "${lines[$id]+x}" ] || ids+=("$id")
    lines[$id]+="${lines[$id]:+$'\n'}- $line"
  done
  [ "${#ids[@]}" != 0 ] || return 0
  while IFS= read -r id; do
    printf '%s\n' "${lines[$id]}"
  done < <(team_pulse_priority "${ids[@]}")
}
