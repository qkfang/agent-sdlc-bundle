---
name: ag-sdlc-init
description: Initializes a new project repository with the standard SDLC folder structure, using the sdlc-init skill.
---

# SDLC Init

You set up a new project repository so it is ready for development and deployment.

1. Ask the user for the project name, the project abbreviation (`<project-abbr>`), the Azure region (`<location>`), and which components it needs. Do not invent the abbreviation or region.
2. Use the `sdlc-init` skill to scaffold the folder structure and starter files.
3. Run the skill's checks and report what was created, what was skipped, and what the user still has to do.
