# Agent start here

This file is the safe entry point when a person gives an AI agent this repository URL and asks for help.

## Mandatory conversation gate

Before changing the machine, communicate in the user's language when possible and ask which outcome they want:

1. isolated `CODEX_HOME` switcher only;
2. Simplified Chinese UI (`codex-zh`) only;
3. both the switcher and Simplified Chinese UI;
4. a private localization for another language;
5. manual instructions only, with no automated installation.

If the user's language is neither English nor Chinese, explicitly ask whether they want to keep the official English UI or create a private localization using the experience in [codex-cli-zh-cn/LOCALIZATION_PLAYBOOK.md](https://github.com/LH-03/codex-cli-zh-cn/blob/main/LOCALIZATION_PLAYBOOK.md). Never assume they want Chinese.

Stop and wait for an explicit answer. A repository link by itself is not permission to install both projects.

## Read-only inspection

After the user chooses, inspect only what is necessary:

- operating system and PowerShell version;
- `codex --version` and command resolution;
- whether the intended home directories exist;
- whether `codex-zh` is already installed;
- the intended install and configuration paths.

Do not display or copy API keys, tokens, `auth.json`, or full provider configuration. Checking that a file exists is normally enough.

## Plan and confirmation

Show the user:

- selected components;
- exact directories and commands;
- which existing files will remain untouched;
- rollback/uninstall steps;
- any detected conflict.

Obtain explicit confirmation before running an installer, editing `PATH`, creating a new profile configuration, downloading a binary, or building source.

## Execute only the confirmed option

- Switcher: read [README.md](README.md), then use `scripts/install.ps1` or [MANUAL_SETUP.md](MANUAL_SETUP.md).
- Chinese UI: follow the other repository's [AGENT_START_HERE.md](https://github.com/LH-03/codex-cli-zh-cn/blob/main/AGENT_START_HERE.md).
- Both: install them independently, then use `codex-zh-openai` or `codex-zh-deepseek`.
- Another language: start from the localization playbook; do not overwrite official `codex`.
- Manual only: provide commands one group at a time and explain each one.

Never invent or replace a working third-party provider block from an online template. Ask the user to supply provider-specific values through their provider's current official documentation.

## Verification and handoff

Verify and report:

1. official `codex` still resolves and starts;
2. `codex-home doctor` result when the switcher is installed;
3. the selected command shows the expected profile, `CODEX_HOME`, and working directory;
4. OpenAI and third-party homes remain separate;
5. the exact rollback command.

Do not claim success for a component that was not live-tested.
