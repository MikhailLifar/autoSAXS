# commit

The command arguments are:
a commit message;
(optional) a specific version to update the autosaxs package to;
Inocation examples:
/commit "commit message"
/commit "commit message" version=new.version.update.to

This workflow runs only on the laptop (mikllaptop), which owns pushing `main`.
On the VPS (`/home/mslifar/KurchatovCoop/autosaxs`), do not run this workflow. To check changes there, run `MPLBACKEND=Agg bash helpers/run_tests.sh` from the repo root.

When the command is invoked, you should follow these steps:

Run `git status`:
```bash
cd /home/mikl/KurchatovCoop/autosaxs
git status
```

Then:
- If there are any untracked files, you MUST STOP the workflow and ask the user which untracked files should be added with `git add`.
- After receiving the user response:
  - If the user wants to add some files, run `git add <paths...>` exactly for those files.
  - If the user wants to add none of them, do not run `git add`. 
  - Continue the workflow.

From here, run all the commands within the workflow with unrestricted permissions (`all`) to avoid failures.

Run tests (required):
```bash
cd /home/mikl/KurchatovCoop/autosaxs
bash helpers/run_tests.sh
```

Then:
- If the tests script fails (non-zero exit code), read the output (and `commit.log`) and produce a report describing the failures, likely root causes, and possible fixes. DON'T TRY TO FIX THE CODE.
- IF AND ONLY IF ALL TESTS PASS, run the pre-commit updates:
```bash
cd /home/mikl/KurchatovCoop/autosaxs
bash helpers/run_precommit_updates.sh [<new_version_if_provided_in_command_arguments>]
```
- IF AND ONLY IF the pre-commit updates succeed (exit code 0), rebuild the standalone installer ZIPs (output under `dist/`, gitignored):
```bash
cd /home/mikl/KurchatovCoop/autosaxs
bash scripts/pack_installers.sh
```
- IF AND ONLY IF packing succeeds (exit code 0), run git commit and git push (do NOT run git add here). On `main`, `helpers/push_main.sh` pushes and then syncs the VPS checkout; any other branch uses plain `git push`:
```bash
cd /home/mikl/KurchatovCoop/autosaxs
git commit -a -m "message from the command argument (use verbatim; do not transform or substitute)"
if [[ "$(git branch --show-current)" == "main" ]]; then
  bash helpers/push_main.sh
else
  git push
fi
```
- If the push to `main` landed but the VPS sync failed, retry only the sync with `bash helpers/push_main.sh --sync-only`.
