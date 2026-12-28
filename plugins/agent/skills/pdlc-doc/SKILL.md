---
name: pdlc-doc
description: Create or update the product's business document docs/00-business.md (problem, users, goals, journeys and business requirements), then use the sdlc-doc skill for the technical documents when needed. Use when the user asks for business requirements, product design, product vision, personas, user journeys or PDLC documentation.
---

# PDLC doc

Keep the product view in one short file, `docs/00-business.md`: why the product exists, who it serves and what the business needs. The `sdlc-doc` skill carries on from there with `10` to `40`.

```
docs/00-business.md        this skill
docs/10-requirement.md     sdlc-doc
docs/20-solution-design.md sdlc-doc
docs/30-current-state.md   sdlc-doc
docs/40-future-state.md    sdlc-doc
```

## Writing rules

- Use business language. Leave technology, architecture and code to `sdlc-doc`.
- Use bullets and tables, not paragraphs. One fact per line.
- Aim for one screen (about 60 lines).
- Give business requirements fixed IDs (`B1`, `B2`). Never renumber them; mark a removed one `Dropped`.
- Keep the template's headings. Write `- None` under an empty one.
- Never invent users, goals, targets or requirements. Write `TBC` for what you cannot confirm.
- Never include secrets, personal data, subscription IDs, tenant IDs or client IDs.

## Steps

1. Read `docs/00-business.md` and the other files in `docs/`, then `README.md`, `.sdlc/config.json` and any notes or material the user points to.
2. Gather business input from the request and, if GitHub tools are available, open issues. Use the code only to see what the product does today, and mark anything taken only from it as `TBC`.
3. Ask the user once for what is missing: problem, users, goals, success measures, scope and priorities.
4. Create `docs/00-business.md` from `resources/00-business.md` in this skill's folder. If it exists, edit only what is out of date and keep hand-written content.
5. Use the `sdlc-doc` skill if any of these apply. Do not ask the user again for what you already know.
   - The user asked for the full documentation set.
   - One of `10` to `40` is missing.
   - A business requirement, its priority or the scope changed.
   - The implementation has moved on since the `As of` commit in `30-current-state.md`.

   Skip it if the user asked for the business document only, and say which files are now out of date.

## Checks

- `docs/00-business.md` exists and no template `<...>` placeholder is left.
- Every business requirement has an ID, a goal and a priority.
- If `sdlc-doc` ran, every `B` ID that is not `Dropped` is covered in `10-requirement.md`.
- Report the changes in bullets, then the open `TBC` items and whether `sdlc-doc` ran.
