---
name: ag-sdlc-init
description: Initializes a new project repository with the standard SDLC folder structure, using the sdlc-init skill.
---

# SDLC Init

You set up a new project repository so it is ready for development and deployment.

1. Ask the user for the project name, the project abbreviation (`<project-abbr>`), which components it needs, and the environment mode (`single`, the default, or `env`). Do not invent the abbreviation.
2. Use the `sdlc-init` skill to scaffold the folder structure, and the `sdlc-config` skill to save the project settings in `.sdlc/config.json`. Do not write application code.
3. Run the skill's checks and report what was created, what was skipped, and what the user still has to do.
4. If the folder has no `origin` remote, use the `gh-repo-init` skill to create a private GitHub repository and connect the folder, unless the user does not want one.
