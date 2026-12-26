---
name: release
description: Prepare a release, including changelog entries, version bump, release notes, and a deployment or rollback checklist. Use when the user asks to prepare, tag, or document a release or deployment.
---

# Release

## Steps

1. Identify the changes since the last release from commits and merged pull requests.
2. Group changes into added, changed, fixed, and removed. Call out breaking changes.
3. Propose the version bump according to semantic versioning.
4. Draft release notes and the changelog entry. Follow the project's existing changelog format.
5. Write a deployment checklist and a rollback plan.
6. Confirm that the build and tests pass on the release commit before tagging.

## Output

- Proposed version
- Changelog entry and release notes
- Deployment checklist
- Rollback plan
