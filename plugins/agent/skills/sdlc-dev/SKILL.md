---
name: sdlc-dev
description: Build a feature or fix, then run the whole project locally for the developer to test, without committing, pushing or deploying. Use when the user asks for sdlc-dev, or to build or fix something and try it locally. To also push and verify it in the cloud, use sdlc-dev-cloud.
---

# SDLC dev

Make the change and leave every app running on this machine. The developer tests it. Nothing is committed or deployed, to save time.

## Rules

- Do not commit, push, open pull requests, start workflows or deploy (`deploy/*.ps1`, `az deployment`, app publishing).
- Reading from Azure is fine, such as a run script looking up an endpoint. Do not change Azure resources.
- A local app may use real cloud data. Do not change or delete it. Tests use their own data.
- Never write secrets, subscription IDs, tenant IDs or client IDs into tracked files.

## Steps

1. Read `AGENTS.md`, `docs/sdlc/rules.md`, `README.md` and `.sdlc/config.json`, if present.
2. Make the change, with tests for the new behaviour. If the user only asks to run the project, skip this.
3. For each app under `src/`, find how it runs: `README.md`, then `script/run*.ps1`, then its manifest (`package.json` scripts, `launchSettings.json`, `func start`).
4. Build and run the tests. Fix failures.
5. Start all apps as background processes that keep running after your reply, APIs before their clients. Point clients at the local APIs.
   - Restart an app of this project that runs old code or locks the build. Stop it by process ID. Ask before stopping anything else.
6. Check that each app responds, and try the change against it: in the browser for UI, with requests for APIs.

If the change needs new Azure resources or settings, edit the Bicep and check it with `az bicep build-params --file infra/main.bicepparam --stdout`. Do not deploy it. Say what does not work locally until it is deployed.

## Report

- Each app's URL and process ID.
- What to test.
- What you checked, and what you could not.
- The uncommitted files. `sdlc-dev-cloud` ships them.
