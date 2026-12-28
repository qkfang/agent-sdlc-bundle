---
name: sp-az-mcap-init
description: Record the special rules of an MCAP Azure subscription in the project's AGENTS.md, so agents know that API keys are blocked and that the SecurityControl=Ignore tag allows them for one day only. Use when the user says the project deploys to an MCAP subscription, or asks for sp-az-mcap-init.
---

# MCAP subscription init

Note the MCAP subscription rules in the repository. Change only `AGENTS.md`; do not tag or change Azure resources.

## Steps

1. If `AGENTS.md` in the repository root has no `## MCAP subscription` section, append `resources/mcap.md` from this skill's folder. Create `AGENTS.md` if it does not exist.
2. If the section exists, update it to match `resources/mcap.md` and leave the rest of the file unchanged.
3. Tell the user what was added.
