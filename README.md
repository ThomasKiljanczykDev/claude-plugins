# claude-plugins

[![CI](https://github.com/ThomasKiljanczykDev/claude-plugins/actions/workflows/ci.yml/badge.svg)](https://github.com/ThomasKiljanczykDev/claude-plugins/actions/workflows/ci.yml)

A personal [Claude Code](https://code.claude.com) plugin marketplace.

## Install

Add the marketplace once:

```
/plugin marketplace add ThomasKiljanczykDev/claude-plugins
```

Then install any plugin from it:

```
/plugin install <plugin>@thomaskiljanczyk
```

From a shell, use `claude plugin marketplace add …` and `claude plugin install …`.
Updates are not automatic by default: turn on auto-update for this marketplace in
`/plugin` → Marketplaces, or run `claude plugin marketplace update thomaskiljanczyk`.

## Plugins

| Plugin | Description | Platform |
| --- | --- | --- |
| [caffeine](plugins/caffeine) | Keep your Mac awake from Claude Code, per session, with optional duration and display control. | macOS |

## Development

```sh
claude --plugin-dir ./plugins/caffeine        # try a plugin without installing it
claude plugin validate . --strict             # marketplace manifest
claude plugin validate plugins/caffeine --strict
bats tests/                                   # macOS only
shellcheck plugins/*/scripts/* tests/*.bats
shfmt -d plugins tests
```

### Releasing

1. Bump `version` in `plugins/<plugin>/.claude-plugin/plugin.json`. The marketplace entry
   carries no version, so this is the only place to change.
2. Add a `## [x.y.z] - YYYY-MM-DD` section to `plugins/<plugin>/CHANGELOG.md`.
3. Merge to `main`, then tag and push: `git tag <plugin>-vx.y.z && git push origin <plugin>-vx.y.z`.

The release workflow checks that the tag matches `plugin.json` and publishes a GitHub
release with that version's changelog section.

## License

[MIT](LICENSE)
