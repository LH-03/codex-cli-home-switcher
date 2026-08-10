# Decision and verification reference

## Choice mapping

| Owner choice | Repository/action |
| --- | --- |
| Switcher only | This repository; install `codex-home` and requested shims |
| Chinese UI only | `LH-03/codex-cli-zh-cn`; keep the official CLI |
| Both | Install independently; combine only at launch time |
| Another language | Use the companion localization playbook; create a distinct binary |
| Manual only | Use `MANUAL_SETUP.md`; do not run installers |

## Inspection boundary

Safe by default: OS, PowerShell version, `codex --version`, command paths, and whether intended files/directories exist.

Sensitive by default: credential contents, API keys, tokens, complete `auth.json`, complete provider blocks, session content, logs, and user prompts. Do not read or echo them unless the user explicitly asks and the task truly requires it.

## Required final checks

- Official `codex` still resolves.
- Switcher `doctor` succeeds for requested homes.
- Launch banner shows the intended profile, CLI, `CODEX_HOME`, and working directory.
- The selected CLI can start or report its version as appropriate.
- No home was copied, merged, or renamed.
- Report the exact uninstall/rollback command and any untested area.
