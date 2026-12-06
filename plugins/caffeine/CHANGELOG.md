# Changelog

All notable changes to the caffeine plugin. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow
[Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-06

### Added

- `/caffeine:on [duration] [display]`: keep the Mac awake until `/caffeine:off`, the
  duration ends, or the Claude Code session exits.
- `/caffeine:off [all]`: stop this session's instance, or every instance.
- `/caffeine:status`: show this session's state and how many others are active.
- `scripts/caffeine`: the same controls from a terminal, using a shared instance.
