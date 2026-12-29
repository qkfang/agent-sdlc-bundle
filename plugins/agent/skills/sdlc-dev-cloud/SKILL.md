---
name: sdlc-dev-cloud
description: Build a feature or fix, test it locally, then commit, push and watch the GitHub Actions runs, fixing failures until they succeed. Use when the user asks for sdlc-dev-cloud, or to fix or build something and ship, deploy or push it to the cloud.
---

# SDLC dev cloud

Make the change, test it locally, then deploy it through GitHub Actions. The work is done only when the workflow runs succeed.

## Requirements

- GitHub CLI, signed in with `gh auth login`.
- An `origin` remote, and deployment workflows that are set up. Otherwise, use the `sdlc-az-deploy` skill first.

## Rules

- Using this skill approves committing and pushing. Do not ask again.
- Deploy only through GitHub Actions. Do not run `deploy/*.ps1`, except with `-WhatIf`.
- Commit only this task's changes, including those left by `sdlc-dev`. Leave other changes, and ask if unsure.
- Never force push, delete Azure resources, or commit secrets, subscription IDs, tenant IDs or client IDs.

## Steps

### 1. Build and test locally

Follow Steps in the `sdlc-dev` skill (`../sdlc-dev/SKILL.md`). Its rule against committing and deploying does not apply here. Do not push while the build or a test fails.

If `infra/` changed, run `./deploy/deploy.ps1 -WhatIf`. Ask before pushing a deletion or an unexpected change.

### 2. Commit and push

1. Workflows deploy from the default branch. On another branch, ask whether to merge into it or open a pull request.
2. Commit and push. If the push is rejected, run `git pull --rebase`, test again and push.

### 3. Watch the runs

```pwsh
gh run list --commit <sha> --json databaseId,workflowName,status,conclusion,url
gh run watch <run-id> --exit-status
gh run view <run-id> --log-failed
```

- Runs can take a few seconds to appear. Watch every run of the commit, `10-infra` first.
- If an app run failed because `10-infra` had not finished, run `gh run rerun <run-id> --failed`.
- If no run started, check the workflow's `on.push.paths`. If the change should deploy, run `gh workflow run <file> --ref <branch>`.

### 4. Fix failures

1. Find the cause in the log. Fix it, test locally, commit, push and watch again. The `sdlc-az-deploy` skill lists common errors.
2. A fix may not match the paths of the workflow that failed. Start it with `gh workflow run <file> --ref <branch>`.
3. Stop and report if the fix needs rights or a value only the user has, or the same error remains after three fixes.

### 5. Verify and report

Check each deployed app's `/health` or home page, and the change where you can without changing real data. Report the local test results, the commits, each run with its URL and result, and each app URL. Say plainly what is not verified.
