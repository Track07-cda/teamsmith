# Tasks

One implementation brief for the chosen whole-directory route, followed by non-author verification. Work only in isolated roots. The earlier per-page plan, second-write failure and partial-batch repair are superseded by one exact destination and a single creation attempt.

## 1. CLI and single shared entry

- [x] 1.1 Add the pre-config Bash command, reusing `cmd-init.sh`'s package, inventory and link operations. In `install-shape.sh` reuse the private `pack` installation A outside Git with npm pointing to B. Redirect A's daily directory into complete B: A's npm command must fail before creating the target. Restore A; both normal bin link and prefix alias must work. Check missing, misnamed and redirected pages including `handover`, a redirected tree and a project-only copy. Require source errors without substitution or writes.
- [x] 1.2 Check the exact single link, source and result from an empty HOME and with pre-existing direct links, a broken direct link, handwritten `handover` and unrelated entries. Compare parent identity, old link texts, file bytes and modes, settings and project resources. Run inside an old project whose config would leave a marker if sourced; require no marker. Check a no-write repeat including a matching relative link. At the bundle name separately refuse foreign and broken links, files and directories. Retain existing project, direct installer and undeclared-page checks.
- [x] 1.3 In the same private link check, just before the **only** creation, put a real directory at the predetermined full bundle name, then exec real `ln` with original arguments and status. Repeat with a directory link to B. Require nonzero, no replacement, no nested `skills` or other write inside either directory and no reported creation. Move the obstacle aside; retry adds one link. In a disposable copy revert to `ln -s "$src" "$dest"`: nested write or false success must fail the comparison; restore and recheck. Never simulate the exit code.
- [x] 1.4 Register the start-group entry and both help languages; use the existing `skills` comparison with private HOME. Check the group and three equivalent help forms, whole-directory scope, shared write followed by a skip, unchanged project and exit 2 on unsupported options. README §Install must show the working Pi-package route needs nothing further and the optional CLI route needs no project.

## 2. Upgrade, discovery and recovery

- [x] 2.1 Update `references/migration.md` §6 and `upgrade-recipe.sh` with separate first adoption and same-path updates. Replace the single daily-link/script receipt with the actual bundle target and inventory comparison. From the private install, follow recovery after creation, skip, late failure and loss of the creation receipt. Confirm only this invocation's still-matching creation is unlinked; preserve a redirect and another terminal's same-source addition. Compare to the baseline plus external changes, restore originals only to free names and recheck discovery. Correct README's legacy uninstall warning against its actual scope; never use it to undo. Package bytes must not revert.
- [x] 2.2 Revise `cmd-watch.sh` and `cmd-update.sh` advice. With the same outside-Git prefix run `team version --check` in a configured private project alongside a foreign `handover`. Require path, disk and session results without copy inference or script advice. Refine `updatecheck` to require the npm command and optional first adoption only, no chained installer or repeat requirement. Verify cache, other versions, opt-out, preview, startup outcome and unchanged links across both reports.
- [x] 2.3 Document and exercise the discovery distinction below with the existing private package and Pi's actual list. Record same-session reload evidence for changed content, a new unique name, missing page and filtering; an installer rerun or a new Pi process cannot prove this upgrade scenario. Compare each selected file with the inventory and retain available diagnostics, not just counts. Evidence: 94d48cba, d63c713a, 7d733702.

## 3. Independent integration evidence

- [x] 3.1 Have a non-author verify the candidate and merged revision in separate clean private roots. Record command statuses, actual selections and the discovery comparisons below, plus a legacy installer check against a disposable target containing a foreign link. Check that project setup and the old script still behave as before. Stop on real paths, unexpected external access or missing evidence. Evidence: 121f4564, 47382ae5, 1d169d65.

### Discovery comparisons

Use one isolated, idle Pi SDK session for each before/after pair. Read `session.resourceLoader.getSkills()` and await `session.reload()` between observations; no prompt, directed `--skill`, additional extensions, model call or live sessions. The existing RPC `get_commands` can corroborate selected pages, not prove rejected candidates or an in-session refresh. Record Pi version, trust, filters, path, resolved file, source and a distinguishing content marker per name.

1. **No direct entries, no Pi package.** With one link to A expect five names including `handover`. Replace A at the same path, changing an existing description and adding a valid unique sixth Skill without editing a list. Reload and require both changes and unchanged link identity. Remove one declared page in the private source, reload and require its loss, then restore. No `team install` between observations. Exclude the new path in the private discovery inputs and check its loss and return; break the bundle target and distinguish lost discovery from the still-present link.
2. **Old direct entries.** Compare old links alone with the same links plus the bundle. Include a same-file duplicate, distinct old page, handwritten `handover` and dangling direct entry. Check real-file deduplication, first eligible winner rather than newest version, nested availability where the direct link is broken, and untouched old paths. Do not assume a directory enumeration order; use observed contenders and diagnostics. Removing the confirmed new link restores the old discovery set absent other changes.
3. **Pi package and project.** Start with the pre-staged user package alone; no link is needed. Keep that package, version and filters fixed. In a trusted project with distinct old daily/setup pages compare before and after adding only A's bundle link, then change only cwd to a non-project directory. Under ordinary Pi 1.10.0 discovery expect project/project/package/package/package → project/project/shared/shared/shared → all shared (daily/setup/config/worker/handover). Investigate discrepancies; never infer a conflict record from a winner alone.

### Verification scope

Use a fresh disk-backed sandbox under `/var/tmp` with private HOME, Pi user/session directories, npm config/cache/prefix, project and tooling paths. Clear inherited project, extension, provider and credential settings. No outside network or live installs; use local tarballs and pre-staged package resources only. Remove only that sandbox after preserving redacted evidence.

```bash
T=skills/teamsmith/tests
bash "$T/install-shape.sh" surfaces pack install conflict extension flip
bash "$T/routes.sh" walk
bash "$T/help-surface.sh" --select coverage,route
TEAM_HELP_SURFACE_ONLY=install bash "$T/help-surface.sh" --select claims
bash "$T/upgrade-recipe.sh" --select doc,walk
bash "$T/task-model-routing.sh" --select updatecheck
openspec validate install-global-skills --strict
```

Reuse existing checks and the independent discovery walkthrough; no new suite, gate section, state file or product test mode. Report unrun groups as unrun. Stubbed installer calls or four individual file parses are not evidence for the linked tree.
