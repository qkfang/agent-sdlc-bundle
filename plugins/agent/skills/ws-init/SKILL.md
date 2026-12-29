---
name: ws-init
description: Set up a local-only agent workspace for working on documents and presentations with GitHub Copilot from existing data, with input/raw, input/kb, output and src folders and a local Git repository that is never pushed. Use when the user asks to initialize, set up or scaffold an agent workspace or a document or presentation workspace, or asks for ws-init.
---

# Workspace init

Set up a local folder where GitHub Copilot works on documents and presentations, using the files the user adds and the data they can already access. The workspace has a local Git repository only. Never create a remote, add a remote or push.

## Inputs

Ask the user for anything you cannot infer from the request or the existing folder.

| Placeholder | Meaning | Example |
| --- | --- | --- |
| `<workspace-name>` | Workspace name, kebab-case | `quarterly-review` |
| `<app>` | Names of the folders under `src/` | `deck-builder` |

## Structure

```
<workspace-name>/
  input/raw/              files added manually by the user
    docs/  specs/  chats/  transcripts/  videos/
  input/kb/               Markdown knowledge base, built by ws-input
  output/                 one folder per task, created by ws-goal, with answers and deliverables
  src/<app>/              code of helper apps
  .mcp.json               copied from resources/.mcp.json
  AGENTS.md               copied from resources/rules.md
  .gitignore              copied from resources/.gitignore
  README.md
```

If the user names no app, create `src/` only.

## Rules

- Never overwrite an existing file. Add what is missing and report what was skipped.
- Put an empty `.gitkeep` in each folder that has no other file, because Git does not track empty folders.
- Never write secrets or tenant IDs into tracked files. The one exception is the `oauthClientId` in `.mcp.json`, which is Microsoft's public Work IQ client and is needed to sign in.
- Do not use the `gh-repo-init` or `sdlc-init` skills, and do not create application code, CI workflows or infrastructure files.

## Steps

1. Inspect the target folder and collect the inputs above. Stop and ask the user if `git remote` lists a remote, or if the folder is inside another repository. Do not remove a remote yourself.
2. Create the folders in the structure above.
3. Copy `resources/rules.md` from this skill's folder to `AGENTS.md`. If the file exists, append the missing rules instead of overwriting it.
4. Copy `resources/.mcp.json` from this skill's folder to `.mcp.json`, as-is. If the file exists, add the missing servers to its `mcpServers` object instead of overwriting it. The servers are Microsoft Learn and Work IQ (Microsoft 365 data, needs a work account that the tenant allows). Data sources the user has already set up stay in place.
5. Copy `resources/.gitignore` from this skill's folder to `.gitignore`. If the file exists, append the missing entries instead of overwriting it. Then create `README.md`.
6. Run `git init` if the folder is not a repository.
7. Copy `resources/pre-push` from this skill's folder to `.git/hooks/pre-push`, with LF line endings, and run `chmod +x` on it on macOS or Linux. Then run `git config --local core.hooksPath .git/hooks`, so a global hooks path cannot bypass it. If a different `pre-push` hook exists, ask the user before replacing it.
8. Commit the workspace locally.
9. Run the checks below and report the results. Tell the user to add their source files to `input/raw/` and to start a task with `ws-goal`.

## Content guidance

- `README.md`: the workspace name and purpose, the folder table, a note that the rules are in `AGENTS.md`, and that the repository is local only.

## Checks

- Check that every folder in the structure exists.
- Check that `.mcp.json` and `AGENTS.md` exist and that the JSON parses.
- Check that `git remote` prints nothing.
- Run `git push --dry-run . HEAD:refs/heads/push-test` and check that the hook rejects it.
- Check `git status` to confirm the commit succeeded and no secret is tracked.
