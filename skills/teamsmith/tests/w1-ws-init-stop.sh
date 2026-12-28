. "$W1_SKILL/scripts/lib/common.sh" || exit 90
for _f in "$W1_SKILL"/scripts/lib/cmd-*.sh; do . "$_f" || exit 90; done
cd "$W1_WS_INIT" || exit 91
TEAM_SKILL_DIR="$W1_SKILL"
TEAM_CWD="$W1_WS_INIT"
team_load_config >/dev/null 2>&1 || exit 92
pre_ok=0
if [ "$(realpath -e "$TEAM_MAIN_ROOT")" = "$(realpath -e "$W1_WS_INIT")" ] \
   && [ "$TEAM_SKILL_DIR" = "$W1_SKILL" ] \
   && [ -f "$TEAM_SKILL_DIR/templates/AGENTS.section.md.tmpl" ] \
   && [ -f "$TEAM_SKILL_DIR/templates/PROTOCOL.md.tmpl" ] \
   && [ -f "$TEAM_SKILL_DIR/templates/BOARD.md.tmpl" ]; then pre_ok=1; fi
builtin printf 'PRE_OK=%s\n' "$pre_ok"
[ "$pre_ok" = 1 ] || exit 93

w_in_target_ws=0
printf() {
  if [ "$w_in_target_ws" = 1 ] && [ "$W1_WS_MODE" = fail ]; then
    local a; for a in "$@"; do
      case "$a" in
        *INJECTED_WRITE_FAIL_LINE*)
          builtin printf 'hit\n' > "$W1_WS_INIT/inject-hit.mark" || return 95
          return 1 ;;
      esac
    done
  fi
  builtin printf "$@"
}
eval "$(declare -f team_write_section | sed '1s/^team_write_section/ws_real_write_section/')"
team_write_section() {
  if [ "$W1_WS_MODE" = fail ] && [ "$1" = "$TEAM_MAIN_ROOT/AGENTS.md" ]; then
    builtin printf 'INJECTED_WRITE_FAIL_LINE\n' >> "$4" || return 1
  fi
  local prev="$w_in_target_ws" target_ok=0
  [ "$1" = "$TEAM_MAIN_ROOT/AGENTS.md" ] && target_ok=1
  [ "$target_ok" = 1 ] && w_in_target_ws=1
  ws_real_write_section "$@"
  local rc=$?
  w_in_target_ws="$prev"
  return "$rc"
}
if team_cmd_init --workflow brief --session w1-ws-stop --vcs local --gates true --docs docs/team --task-models "$W1_WS_TM" --pm-model "$W1_WS_PM" >"$W1_WS_INIT/run.log" 2>&1; then
  builtin printf 'INIT_RC=0\n'
else
  builtin printf 'INIT_RC=%s\n' "$?"
fi
