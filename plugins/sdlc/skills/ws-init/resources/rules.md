# Workspace rules

This is a local workspace for working on documents and presentations.

## Folders

- `input/`: source files added by the user. Read only. Never edit, move or delete them.
- `staging/`: retrieved information and context references. Record the source (link or file path) and the date retrieved in each file.
- `output/`: deliverables, such as markdown files and presentations.
- `src/<app>/`: code of helper apps, for example to generate or convert documents. They write to `output/`.

## Working

- Use `input/` and `staging/` first. Retrieve more only when they are not enough, and save it to `staging/`.
- Base statements on the sources. Do not invent facts or figures, and say when something is missing.
- Keep writing simple and precise.

## Local only

- Commit locally. Never push, add a remote, or create a remote repository.
- Never upload, send, share or publish workspace content.
- Use remote data sources to read only.
- Never write secrets into tracked files. Use an untracked `.env` file.
