---
name: sdlc-doc
description: Create or update the project's requirement, solution design, current state and future state documents in docs/, based on the current implementation and recent development. Use when the user asks to write or update project documentation or the solution design, record the current or future state, or catch up on what has changed.
---

# SDLC doc

Keep four short Markdown files in `docs/`, so a person can catch up in a few minutes. Change documentation only, never code.

| File | Answers | Based on |
| --- | --- | --- |
| `docs/10-requirement.md` | What must it do, and why? | `docs/00-business.md`, user, `README.md`, `spec/`, issues |
| `docs/20-solution-design.md` | How is it built? | `src/`, `infra/`, `deploy/`, workflows |
| `docs/30-current-state.md` | What works today, and what is missing? | Code, tests, Git history, deployments |
| `docs/40-future-state.md` | What comes next? | User, open issues, `TODO` comments |

## Business document

`docs/00-business.md` belongs to the `pdlc-doc` skill. If it exists:

- Read it first, and do not edit it.
- Add a `Business` column with the `B` ID to both requirement tables in `10`. Cover every `B` ID that is not `Dropped`.
- Under `Goal`, `Users` and `Out of scope` in `10`, link to it instead of repeating it.

## Writing rules

- Use bullets and tables, not paragraphs. One fact per line.
- Aim for one screen per file (about 60 lines). Leave out what the code already makes obvious.
- State each fact in one file, and link to it from the others.
- Give requirements fixed IDs (`R1` functional, `N1` non-functional). Use them in the other files and never renumber them.
- Keep the template's headings. Write `- None` under an empty one.
- Never invent requirements, plans or status. Write `TBC` for what you cannot confirm.
- Code shows what was built, not what was asked for. Mark a requirement taken only from code as `TBC` until the user confirms it.
- Never include secrets, subscription IDs, tenant IDs or client IDs.

## Steps

1. Read the existing files in `docs/`, then `README.md`, `.sdlc/config.json` and `docs/sdlc/rules.md`, if present.
2. Find what changed:
   - If `30-current-state.md` has an `As of` commit, run `git log <commit>..HEAD --stat`. Otherwise, review the whole repository.
   - Include uncommitted work from `git status` and `git diff HEAD`, and read new untracked files.
   - Check open issues, pull requests and workflow runs, if GitHub tools are available.
3. Read the code and config behind those changes. Trust them over older documents and commit messages.
4. Create each missing file from the same name in this skill's `resources/` folder. In existing files, edit only what is out of date and keep hand-written content.
5. Update the files in number order:
   - A removed requirement stays in the table, with priority `Dropped`.
   - `30-current-state.md`: give every requirement a status, and set `As of` to today and `git rev-parse --short HEAD`.
   - Move built items from `40-future-state.md` to `30-current-state.md`.
   - Where code and requirements disagree, list it under `Gaps`. Do not rewrite the requirement to match the code.
6. Ask the user once for what the repository cannot show, such as goals, priorities and plans.

## Checks

- All four files exist and no template `<...>` placeholder is left.
- Every ID used in `20`, `30` and `40` exists in `10`, and every ID in `10` has a status in `30`.
- Relative links and Mermaid diagrams are valid.
- `git status` shows that this skill changed only the four files.
- Report the changes per file in bullets, then the open `TBC` items and gaps.
