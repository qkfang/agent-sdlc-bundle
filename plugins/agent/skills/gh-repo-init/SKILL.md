---
name: gh-repo-init
description: Create a private GitHub repository named after the local folder with the GitHub MCP server, and connect the folder to it. Use when the user asks to create, initialize or publish a GitHub repository for a local project, or after sdlc-init when the folder has no origin remote.
---

# GH repo init

Create a private repository on GitHub with the same name as the local folder, and connect the folder to it.

## Requirements

Create the repository with the GitHub MCP server's `create_repository` tool. The remote server in `.mcp.json`, copied by `sdlc-init`, provides it.

If the tool is not available, stop and tell the user how to enable it. Do not fall back to `gh` or the REST API.

- If the `github` server is not configured, add it to `.mcp.json` from `../sdlc-init/resources/.mcp.json` without overwriting other servers.
- VS Code: start the `github` server from **MCP: List Servers** and sign in.
- Copilot CLI: trust the folder, run `/mcp reload`, and run `/mcp auth github` if asked to sign in. If the server still does not load, restart with `copilot --add-github-mcp-toolset repos`, because the built-in GitHub server is read-only by default.

## Rules

- Always create the repository as private.
- Use the folder name as the repository name. If it has characters other than letters, digits, `.`, `_` and `-`, ask the user for a name.
- Never change an existing `origin` remote and never force push.
- Never commit secrets or local settings files such as `.env`. Never put a token in the remote URL.

## Steps

1. In the project folder, run `git rev-parse --show-toplevel`.
   - If it returns this folder, run `git remote get-url origin`. If `origin` exists, report it and stop.
   - If it returns a parent folder, ask the user before creating a nested repository.
   - If it fails, the folder is not a Git repository yet.
2. If `docs/sdlc/rules.md` is missing, and the folder is empty or the user asked for a new project, run the `sdlc-init` skill first. Then continue here.
3. Call `get_me` to get the owner. Use an organization instead only if the user names one.
4. Call `create_repository` with `name`, `private: true`, `autoInit: false`, and `organization` if used. If the name is taken, ask the user whether to connect to the existing repository or use another name.
5. If the folder needs its own Git repository, run `git init -b main`.
6. Run `git remote add origin https://github.com/<owner>/<name>.git`.
7. If there are no commits, run `git add -A`, check `git status` for secrets and local settings files, then run `git commit -m "Initial commit"`. If there are commits, leave uncommitted changes alone and report them.
8. Run `git push -u origin HEAD`. If there is nothing to push, skip this and say so. The push uses the local Git credentials, not the MCP sign-in, so ask the user to sign in if it fails to authenticate.

## Checks

- `git remote -v` shows the new repository.
- After a push, `git ls-remote --heads origin` lists the current branch.
- Report the repository URL and that it is private.
- If `.github/workflows/10-infra.yml` was pushed to `main`, tell the user that its run fails until `deploy/deploy.ps1`, a `dev` environment, and an `AZURE_CREDENTIALS` secret exist. The `sdlc-az-deploy` skill sets these up.
