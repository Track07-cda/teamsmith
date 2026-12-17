# V237 · Pulse 刷新与验收排队说明独立复核

agent: verify · status: PASS（候选静态复核） · time: 2026-12-17 UTC

branch: `task/V237-refresh-and-review-docs` · PR/MR: -

**P557 两处勘误通过。** 可见页面默认每 3 秒刷新数据，巡检默认每 900 秒进行；普通项目验收不会因为别的项目在跑大型测试而自动排队。删除旧标记可免排队的说法后，仍能查到如何判断上级进程是否真的持有同一把锁。V229 指出的两处 `SKILL.md` 已由 `2ee57ce6` 修正。仅核固定候选，不代表运行或合并版通过。

## 交付与范围

本人仅交 `docs/team/reports/V237-verify.md`。在 PM 提供的独立检出使用 `git --no-optional-locks -C <候选>`，以下四项均退出 0：

```text
$ git rev-parse HEAD
50d6d2f24067ec3e9407d5f86063bd9a7b7787f4
$ git status --porcelain
（空）
$ git diff --name-status bb87accc HEAD
A	docs/team/reports/P557-dev-bob.md
M	skills/teamsmith/references/protocol.md
$ git diff --check bb87accc HEAD
（空）
```

逐行读 `git diff bb87accc HEAD` 并核提交：`4f65954f` 仅改 `protocol.md:486,981` 两段，`50d6d2f2` 仅加实施报告，均为 `Agent: dev-bob`。报告第 16–32 行的前后对照、未改范围与实际差异相符；`git diff --name-only 29acc2cb bb87accc -- skills/teamsmith` 为空。未见配置、代码、测试、规格或其他文件变化。

本人任务分支 `git diff --check`、`git diff --cached --check` 均无输出，退出 0；暂存仅本人报告。

## OpenSpec assessment

`change: -`，按 D295 对现行规格作人工语义核对，无新变更清单。下列产品路径相对 `skills/teamsmith/`，规格相对 `openspec/specs/`。

- **完整性：两处均覆盖。** `panel/spec.md:457–492` 对应 `references/protocol.md:486`。`scripts/lib/common.sh:1106,1112`、`cmd-config.sh:140–141` 和 `templates/config.sh.tmpl:112,124` 均为刷新 3、巡检 900。`scripts/lib/cmd-watch.sh:2175,2187,2208–2211` 分传 `--refresh`、`--tick-every`；`scripts/panel/src/App.tsx:2358–2370` 按前者刷新，`main.tsx:151–152,286–289,319` 按后者判断巡检是否到期。因此把刷新改到 7 秒不等于每 7 秒巡检。
- **正确性：排队和执行分开。** `verification/spec.md:132–149` 对应 `references/protocol.md:851–862,939–944,976–981`。`scripts/lib/cmd-review.sh:1074–1085,1130–1133` 仅在要跑检查时按发起仓库的 Git 公共目录排队，入口收到非空 `TEAM_SMOKE_LOCK` 才另申请大型测试的锁，单有 `SMOKE_LOCK` 不算。`:1176–1180,1339–1351,1437–1466,1502–1515,1537–1542` 显示无 `flock` 会提示，等候超限记 `FAIL` 且不执行，真正开始后才计执行超时 `TIMEOUT`。
- **一致性：旧标记既不充分也非必要。** `verification/spec.md:1784–1821` 与 `references/protocol.md:821–829,864–879` 给出判断方法。`scripts/lib/gate-lock.sh:624–681` 逐级核进程及开始时间、资源角色、实际文件、描述符上的 `FLOCK`；`cmd-review.sh:1182–1228`、`tests/smoke.sh:669–695` 据此复用同一资源。只带旧标记而无持锁证明按普通入口排队；已持另一资源则只尝试一次，不原地等待。`docs/team/reports/V227-dev3.md:590–614` 在 `74447d25` 先观察到项目 fd 6、无套件文件，再观察到子进程 fd 8/9 与父进程 fd 6 同时持锁；只引用这个顺序与实际持有证据，不用其退出后读数证明释放，不当作本版重测。
- **入口指引：两处已改。** 对照 `docs/team/reports/V229-verify.md:682,832` 与 `git show -U0 2ee57ce6 -- skills/teamsmith/SKILL.md`，原两处“一律取同一把锁”已删除。现 `SKILL.md:78,360` 区分源码维护与普通项目检查，指向 `references/protocol.md` 第 9b-2 节；`:772–789,851–879,940–944` 仍可查到适用范围、请求条件和复用依据。

## 既有文字另列，不扩大本次范围

- `references/protocol.md:829–831` 的 “or by a live record” 单读易误解成仅凭记录即可复用；同节 `:864–871` 和 `gate-lock.sh:628–651` 明确还要实际持锁。建议后续单独删去前段重复概括，保留后段；本次删除的环境标记说法未再出现为有效凭据。
- `references/protocol.md:483–485` 说活动流默认关闭，`templates/config.sh.tmpl:114` 写 0，但 `panel/spec.md:462–478`、`scripts/lib/common.sh:1117`、`scripts/panel/src/main.tsx:168` 对未设置的默认值为 1。建议另核初始化与未配置的区别；不影响刷新、巡检两个间隔。

## Final assessment

本次改动 CRITICAL 0 · WARNING 0 · SUGGESTION 0。按任务书仅静态核对，未运行产品、`team review`、OpenSpec CLI、测试、容器或其他模型，未取共享锁。Ledger ban: NOT RUN（禁止验收脚本）。Flip: N/A（文字勘误，前后差异见上）。无偏离。

## 12:48 UTC · 合入版静态复核 PASS

独立检出 `d1c4f6b26fd3fa8dcb7db18fea121d5b1c348c87` 仅合入上述两份文件，内容和文件模式逐项等同 `50d6d2f2`，原候选复核结论适用。仅核本次合入范围，不主张整棵树相同，未运行测试。

```text
$ git rev-parse HEAD HEAD^
d1c4f6b26fd3fa8dcb7db18fea121d5b1c348c87
46858e6089c83e7665b63d05fda29b3515ae694a
$ git diff --name-status 46858e60 HEAD
A	docs/team/reports/P557-dev-bob.md
M	skills/teamsmith/references/protocol.md
$ git diff --exit-code 50d6d2f2 HEAD -- skills/teamsmith/references/protocol.md docs/team/reports/P557-dev-bob.md
（空，退出 0）
```

`git ls-tree` 对两版上述路径分别返回 `100644`，报告 `794ad2debd2c784c79d159438028cbb057bb4a9f`、协议 `3f677650a6ffc942c0e1c9e981e4fb13b5089f82`。独立检出 `git status --porcelain`、`git diff --check 46858e60 HEAD` 均无输出，退出 0。
