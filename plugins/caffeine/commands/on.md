---
description: Keep this Mac awake until /caffeine:off or the session ends. Optional duration (90, 30m, 2h) and "display" to keep the screen on.
argument-hint: "[duration] [display]"
disable-model-invocation: true
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/caffeine:*)
---
!`${CLAUDE_PLUGIN_ROOT}/scripts/caffeine on $ARGUMENTS`

Relay the line above to the user as-is, in one line. Do nothing else.
