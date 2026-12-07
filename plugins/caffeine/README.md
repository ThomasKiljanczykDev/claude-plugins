# caffeine

Keep your Mac awake from Claude Code while you wait on long builds, test runs or
background agents, without leaving it awake after you are done.

Each Claude Code session controls its own `caffeinate` process, which exits when that
session exits, so you can run several sessions at once and forgetting to turn it off
costs nothing once the session is closed.

## Requirements

- macOS (uses the built-in `/usr/bin/caffeinate` and `/bin/bash`). On other platforms the
  commands print an error and do nothing.

## Install

```
/plugin marketplace add ThomasKiljanczykDev/claude-plugins
/plugin install caffeine@thomaskiljanczyk
```

## Automatic mode

Hooks keep the Mac awake while Claude is working, with no command needed: awake (up to 1
hour) from each prompt until Claude finishes, asks for input, or the session ends. A manual
`/caffeine:on` always wins: hooks neither replace nor stop it.

## Usage

| Command | What it does |
| --- | --- |
| `/caffeine:on` | Keep the Mac awake until `/caffeine:off` or this session ends. |
| `/caffeine:on 30m` | Same, for at most 30 minutes. Durations: `90`, `90s`, `30m`, `2h`. |
| `/caffeine:on 2h display` | Also keep the screen on. Arguments work in any order. |
| `/caffeine:off` | Stop this session's instance. |
| `/caffeine:off all` | Stop every instance, from all sessions and the terminal. |
| `/caffeine:status` | Show this session's state and how many others are active. |

Running `/caffeine:on` again replaces this session's instance with the new settings.
The commands are user-only: Claude does not run them on its own.

By default the display may sleep and lock; the system, idle sleep and disks stay awake
(`caffeinate -ims`). `display` adds `-d`.

### From a terminal

The script also works on its own. Outside a Claude Code session it uses one shared
instance, which runs until `off` or its duration ends:

```sh
# ~/.zshrc: runs the script from the newest installed version
caffeine() { local s=(~/.claude/plugins/cache/thomaskiljanczyk/caffeine/*/scripts/caffeine(om)); "$s[1]" "$@"; }
```

Then `caffeine on 2h`, `caffeine status`, `caffeine off`.

## Limits

- Closing the lid still sleeps the Mac, unless it is in clamshell mode with an external
  display and power connected. `caffeinate` cannot prevent lid-close sleep.
- On battery, only idle sleep is prevented: system-sleep prevention (`-s`) applies on AC
  power only.
- State lives in `$TMPDIR/claude-caffeine/` and is cleared on restart.
- A resumed session (`claude --resume`) is a new process and starts uncaffeinated.

## Uninstall

```
/caffeine:off all
/plugin uninstall caffeine@thomaskiljanczyk
```

## License

[MIT](../../LICENSE)
