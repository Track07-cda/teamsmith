# Shared expectations for the install, CLI and settings scenarios.
starter_rows() {
  printf '%s\n' $'Feature\t#1a7f37\t0' $'Improvement\t#1a7f37\t0' \
    $'Documentation\t#0969da\t0' $'Testing\t#0969da\t0' $'Maintenance\t#0969da\t0' \
    $'Bug\t#cf222e\t0' $'Urgent\t#cf222e\t20' $'Blocks users\t#cf222e\t40'
}

starter_fixture_paths() { # <expected project> <expected docs> <CLI including any flags...>
  local root="$1" docs="$2" paths; shift 2
  paths="$("$@" paths)" || return 1
  if [[ "$paths" != *"\"main_root\": \"$root\""* || "$paths" != *"\"docs\": \"$docs\""* ]]; then
    printf 'Expected project %s and documents %s, got %s\n' "$root" "$docs" "$paths" >&2
    return 1
  fi
}
