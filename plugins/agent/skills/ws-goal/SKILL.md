---
name: ws-goal
description: Start a new task in a ws-init workspace by creating output/yyyy-mm-dd-<goal>/goal.md with the purpose, the original request and the questions to be answered. Use when the user asks to start a new goal or task in a workspace, records questions to be answered, pastes a customer request to work on, or asks for ws-goal.
---

# Workspace goal

Create the folder for one task and define what it has to answer. Do not research or answer the questions here; `ws-input` and `ws-output` do that.

## Inputs

Ask the user once for what you cannot infer from the request.

| Placeholder | Meaning | Example |
| --- | --- | --- |
| `<goal>` | Short task name, kebab-case | `contoso-private-endpoint` |
| Purpose | Why the task exists and who the answer is for | Reply to the customer before their design review |
| Questions | What must be answered | Can the app run without public access? |
| Deliverables | Drafts wanted, and for whom | Email reply to the customer |

## Steps

1. Check that `input/` and `output/` exist. If not, use the `ws-init` skill first.
2. If a folder in `output/` already covers this goal, ask whether to update it or start a new one.
3. Get today's local date from the system (`Get-Date -Format yyyy-MM-dd`, or `date +%F`).
4. Copy `resources/goal.md` from this skill's folder to `output/<yyyy-mm-dd>-<goal>/goal.md` and fill it in:
   - `Original request`: the user's words and any pasted text, verbatim.
   - `Questions`: one row per question, with fixed IDs (`Q1`, `Q2`). Mark a question you derived, rather than were asked, as `(suggested)`.
   - `Background`: customer, people, products, keywords and time range. `ws-input` searches with them. Write `TBC` for what you do not know.
5. Commit locally.
6. Show the questions, list the files worth copying into `input/raw/`, and suggest `ws-input` next.

## Checks

- `goal.md` exists and no template `<...>` placeholder is left.
- Every question has an ID and a status.
