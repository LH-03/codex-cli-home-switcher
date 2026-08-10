---
name: setup-codex-cli-tools
description: Safely inspect and set up Codex CLI home isolation, the optional Simplified Chinese UI, both together, or a private localization for another language. Use when a user gives this repository URL, asks to switch OpenAI and compatible-provider Codex environments, or wants an agent-managed Codex CLI installation. Always clarify the desired components and obtain explicit confirmation before writing.
---

# Set up Codex CLI tools

Use this workflow to turn a repository link into a safe, owner-confirmed installation without merging Codex state or exposing credentials.

## Workflow

1. Read the repository-root `AGENT_START_HERE.md` and `README.md`.
2. Communicate in the user's language when possible.
3. Ask the owner to choose: switcher only, Chinese UI only, both, another-language localization, or manual-only instructions.
4. If their language is neither English nor Chinese, ask whether they want the official English UI or a private localization. Never assume Chinese.
5. Stop for the answer before making changes.
6. Inspect only versions, command resolution, intended paths, and existence of state directories. Do not print or copy credentials or provider configuration.
7. Read `references/decision-and-verification.md`, then show exact actions, untouched files, risks, and rollback.
8. Obtain explicit confirmation before installing, downloading, building, editing `PATH`, or creating a path map.
9. Execute only the confirmed option using the repository scripts or the manual guide.
10. Verify official `codex`, selected CLI, profile identity, `CODEX_HOME`, working directory, isolation, and rollback.

Do not replace a known-good provider configuration with a generic template. Do not merge two Codex homes. Do not claim a live test passed if only static checks ran.
