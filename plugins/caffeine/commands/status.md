---
description: Show whether this session is keeping the Mac awake, and how many other sessions are.
disable-model-invocation: true
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/caffeine:*)
---
!`${CLAUDE_PLUGIN_ROOT}/scripts/caffeine status`

Relay the line above to the user as-is, in one line. Do nothing else.
