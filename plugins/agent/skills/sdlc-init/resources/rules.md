# Project rules

These rules apply to every change in this repository.

- Keep description simple and precise, don't write too much notes
- Use Bicep param file
- Project settings (name, abbreviation, resource groups, variables) live in `.sdlc/config.json`. Read them from there instead of hardcoding them.

- Never write secrets, subscription IDs, tenant IDs or client IDs into tracked files. Use GitHub secrets, Key Vault, or an untracked `.env` file.
- Workflows only run tests and call `deploy/*.ps1`. Deployment logic lives in the scripts.
- Resource names use `<type>-<project-abbr>`, for example `rg-<project-abbr>`, `func-<project-abbr>`, `web-<project-abbr>`. Storage accounts take no hyphens.
- If `ENV` is set for an environment in `.sdlc/config.json`, names end with it, for example `web-<project-abbr>-test`. It is blank by default. Resource groups are named in the config.
- Comment only where the code needs clarification.
