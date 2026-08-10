# Repository instructions

## Installation tasks for a user's machine

Read `AGENT_START_HERE.md` before taking action. Ask which component(s) the owner wants, perform read-only inspection, present exact changes and rollback, and wait for explicit confirmation. Never read or publish credentials. Never merge separate `CODEX_HOME` directories.

## Repository maintenance

- Preserve the independent axes: `CODEX_HOME` selects state/provider; `codex` versus `codex-zh` selects the interface.
- Keep Windows PowerShell 5.1 compatibility in shipped scripts.
- Do not hard-code usernames, private paths, API keys, tokens, or provider secrets.
- The installer may update tool-owned files but must not overwrite an existing profile JSON or any Codex home.
- Run `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tests\test-switcher.ps1` after script changes.
- Run `git diff --check` and review the complete staged file list before publishing.
