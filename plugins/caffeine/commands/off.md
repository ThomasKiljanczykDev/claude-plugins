---
description: Let this Mac sleep again. Stops this session's /caffeine:on; "all" stops every session's.
argument-hint: "[all]"
disable-model-invocation: true
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/scripts/caffeine:*)
---
!`${CLAUDE_PLUGIN_ROOT}/scripts/caffeine off $ARGUMENTS`

Relay the line above to the user as-is, in one line. Do nothing else.
