. "$W1_SKILL/scripts/lib/common.sh" || { printf 'lib common load failed\n' >&2; exit 90; }
. "$W1_SKILL/scripts/lib/cmd-project.sh" || { printf 'lib cmd-project load failed\n' >&2; exit 90; }
w_in_section=0
printf() {
  if [ "$w_in_section" = 1 ] && [ "$W1_WS_MODE" = failpart ]; then
    local a; for a in "$@"; do
      case "$a" in
        *INJECTED_WRITE_FAIL_LINE*)
          # 先把前 40 字节真实写入当前重定向的临时文件，再另存同一前缀证明实际命中
          builtin printf '%s' "${a:0:40}" || return 94
          builtin printf '%s' "${a:0:40}" > "$W1_WS_DIR/partial.hit" || return 95
          return 1 ;;
      esac
    done
  fi
  builtin printf "$@"
}
cd "$W1_WS_DIR" || exit 91
AG="$W1_WS_DIR/AGENTS.md"
content="$W1_WS_DIR/in-content.md"
if [ "$W1_WS_KIND" = new ]; then
  rm -f "$AG" || exit 92
  builtin printf 'NEWFILE-LINE-A\nINJECTED_WRITE_FAIL_LINE\nNEWFILE-LINE-B\n' > "$content" || exit 92
elif [ "$W1_WS_KIND" = append ]; then
  builtin printf 'ORIG-LINE-1\nORIG-LINE-2\n' > "$AG" || exit 92
  builtin printf 'LINE-A\nINJECTED_WRITE_FAIL_LINE\nLINE-B\n' > "$content" || exit 92
else
  builtin printf 'HEAD-KEEP\n<!-- teamsmith:begin -->\nOLD-BODY\n<!-- teamsmith:end -->\nTAIL-KEEP\n' > "$AG" || exit 92
  builtin printf 'NEW-LINE-1\nINJECTED_WRITE_FAIL_LINE\nNEW-LINE-2\n' > "$content" || exit 92
fi
if [ "$W1_WS_KIND" != new ]; then chmod 600 "$AG" || exit 92; fi
# 同一环境用普通重定向真实创建一个普通文件，取它的实际权限作为新文件期望权限（不抄产品公式）
rm -f "$W1_WS_DIR/ref.new" || exit 93
( : > "$W1_WS_DIR/ref.new" ) || exit 93
ref_mode="$(stat -c %a "$W1_WS_DIR/ref.new")"
before_existed=0; [ -e "$AG" ] && before_existed=1
before_sha=""; [ "$before_existed" = 0 ] || before_sha="$(sha256sum "$AG" | cut -d' ' -f1)"
rm -f "$W1_WS_DIR/partial.hit" || exit 93
w_in_section=1
out_log="$(team_write_section "$AG" '<!-- teamsmith:begin -->' '<!-- teamsmith:end -->' "$content" 2>&1)"
rc=$?
w_in_section=0
after_existed=0; [ -e "$AG" ] && after_existed=1
same_sha=0
if [ "$before_existed" = 0 ] && [ "$after_existed" = 0 ]; then same_sha=1
elif [ "$before_existed" = 1 ] && [ "$after_existed" = 1 ] && [ "$(sha256sum "$AG" | cut -d' ' -f1)" = "$before_sha" ]; then same_sha=1; fi
says_ok=0
if [[ "$out_log" == *协议段落已刷新* || "$out_log" == *团队协议段落* ]]; then says_ok=1; fi
left_n="$(find "$W1_WS_DIR" -maxdepth 1 -name '.teamsmith-agents.*' | wc -l)"
mode_after="absent"; [ "$after_existed" = 1 ] && mode_after="$(stat -c %a "$AG")"
err_kind="none"
case "$out_log" in
  *原文件复制到临时文件失败*) err_kind="copy" ;;
  *追加写入失败*) err_kind="append-write" ;;
  *临时文件写入失败*) err_kind="tmp-write" ;;
esac
builtin printf 'WS_RC=%s\nEXISTS_BEFORE=%s\nEXISTS_AFTER=%s\nSHA_OR_ABS_SAME=%s\nTMP_LEFT=%s\nHIT_PARTIAL_BYTES=%s\nERR_KIND=%s\nMODE=%s\nREF_MODE=%s\nSAYS_OK=%s\n' \
  "$rc" "$before_existed" "$after_existed" "$same_sha" \
  "$([ "$left_n" = 0 ] && echo 0 || echo 1)" \
  "$([ -f "$W1_WS_DIR/partial.hit" ] && wc -c < "$W1_WS_DIR/partial.hit" | tr -d ' ' || echo 0)" \
  "$err_kind" "$mode_after" "$ref_mode" "$says_ok"
