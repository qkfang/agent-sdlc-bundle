---
name: implement
description: Implement a scoped code change following the project's existing conventions, with small, reviewable edits. Use when the user asks to build, code, or implement a feature or fix from a requirement or design.
---

# Implement

## Steps

1. Confirm the requirement or design you are implementing. If none exists, ask for one or use the `requirements` or `design` skill first.
2. Find existing patterns in the codebase and follow them instead of introducing new ones.
3. Make the smallest change that satisfies the acceptance criteria. Avoid unrelated refactors.
4. Add or update tests for the new behavior.
5. Run the project's existing linter, build, and test commands for the affected area.
6. Summarize what changed, how it was verified, and anything left undone.
