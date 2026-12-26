---
name: review
description: Review a code change for correctness, security, maintainability, and test coverage, and report prioritized findings. Use when the user asks for a code review, PR review, or feedback on a diff.
---

# Review

## Steps

1. Read the full diff and the surrounding code for each changed file.
2. Check correctness first: logic errors, edge cases, error handling, and concurrency.
3. Check security: input validation, secrets, authorization, and injection risks.
4. Check maintainability: naming, duplication, and consistency with nearby code.
5. Check tests: whether they cover the change and would fail without it.
6. Report findings ordered by severity. Each finding should state the location, the problem, and a suggested fix. Say so when there are no issues.

## Output

- Findings by severity (blocker, major, minor, nit)
- Open questions
- Overall recommendation
