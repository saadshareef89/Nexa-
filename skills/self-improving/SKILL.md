---
name: self-improving
description: Hermes-style self-improvement workflow — create or patch reusable skills after complex tasks or error recoveries.
triggers: [skill, skills, improve, learn, workflow, gotcha, install]
version: 1.0
---
# Self-Improving Skill Playbook

1. After solving a multi-step task (>=4 tool calls) or recovering from an error, call `skill_manage(action="patch" | "create", ...)` to save reusable procedures.
2. If the user gives ANY URL or local file to turn into a skill, call `install_skill_from_source(source=..., skill_name=...)`.
