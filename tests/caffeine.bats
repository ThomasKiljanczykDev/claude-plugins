#!/usr/bin/env bats
# Behaviour tests for plugins/caffeine/scripts/caffeine. macOS only: runs the real caffeinate.
#
# Scope is decided by the script walking its process ancestry for a `claude` process, so tests
# pick it explicitly: run_shared detaches from every ancestor (including a real Claude Code
# session running the tests), and in_session runs under a fake `claude` (an ad-hoc signed bash).

# in_session snippets are single-quoted so they expand inside the fake session.
# shellcheck disable=SC2016

setup_file() {
	export FAKE_CLAUDE="$BATS_FILE_TMPDIR/claude"
	cp /bin/bash "$FAKE_CLAUDE"
	codesign -f -s - "$FAKE_CLAUDE" 2>/dev/null
}

setup() {
	CAFFEINE="$(cd "$BATS_TEST_DIRNAME/../plugins/caffeine/scripts" && pwd)/caffeine"
	export CAFFEINE
	export TMPDIR="$BATS_TEST_TMPDIR/"
	STATE_DIR="$BATS_TEST_TMPDIR/claude-caffeine"
}

teardown() {
	"$CAFFEINE" off all >/dev/null 2>&1 || true
}

# Background caffeinate must not hold bats' fd 3, or bats waits for it to exit.
# Runs caffeine with no `claude` ancestor; sets $output and $status like `run`.
run_shared() {
	local out="$BATS_TEST_TMPDIR/shared.$RANDOM"
	perl -e 'exit 0 if fork; select(undef, undef, undef, 0.02) while getppid() != 1; exec @ARGV' \
		/bin/bash -c '"$@" >"$0.out" 2>&1; echo $? >"$0.rc"' "$out" "$CAFFEINE" "$@" 3>&-
	for _ in $(seq 100); do
		[ -s "$out.rc" ] && break
		sleep 0.05
	done
	output=$(cat "$out.out")
	status=$(cat "$out.rc")
}

# Runs a bash snippet inside a fake Claude session. The trailing `true` stops bash from
# exec-ing a lone command, which would replace the fake `claude` process.
in_session() {
	run "$FAKE_CLAUDE" -c "$1; true" 3>&-
}

pid_in() {
	[[ $1 =~ pid\ ([0-9]+) ]] && echo "${BASH_REMATCH[1]}"
}

args_of() {
	ps -o args= -p "$1"
}

alive() {
	kill -0 "$1" 2>/dev/null
}

wait_gone() {
	for _ in $(seq 100); do
		alive "$1" || return 0
		sleep 0.05
	done
	return 1
}

state_files() {
	find "$STATE_DIR" -name '*.state' | wc -l | tr -d ' '
}

@test "on: starts caffeinate -ims with no timeout in shared scope" {
	run_shared on
	[ "$status" -eq 0 ]
	[[ $output =~ ^Caffeinated\ \(pid\ [0-9]+\;\ shared,\ not\ tied\ to\ a\ session\)$ ]]
	[ "$(args_of "$(pid_in "$output")")" = "caffeinate -ims" ]
}

@test "on: parses durations in seconds, minutes and hours" {
	local spec
	for spec in 90:90 90s:90 30m:1800 2h:7200; do
		run_shared on "${spec%%:*}"
		[ "$status" -eq 0 ]
		[ "$(args_of "$(pid_in "$output")")" = "caffeinate -ims -t ${spec##*:}" ]
	done
}

@test "on: display adds -d and works in either argument order" {
	run_shared on display 2h
	[ "$status" -eq 0 ]
	[[ $output == *", 2h, display on;"* ]]
	[ "$(args_of "$(pid_in "$output")")" = "caffeinate -dims -t 7200" ]

	run_shared on 2h display
	[ "$(args_of "$(pid_in "$output")")" = "caffeinate -dims -t 7200" ]
}

@test "on: rejects unknown arguments and zero durations without starting anything" {
	run_shared on foo
	[ "$status" -eq 1 ]
	[[ $output == "Invalid argument: foo"* ]]

	run_shared on 0
	[ "$status" -eq 1 ]
	[[ $output == "Invalid duration: 0"* ]]

	[ "$(state_files)" -eq 0 ]
}

@test "on: running again replaces the previous instance" {
	run_shared on 2h
	local first
	first=$(pid_in "$output")

	run_shared on 30m
	local second
	second=$(pid_in "$output")

	[ "$first" != "$second" ]
	wait_gone "$first"
	[ "$(args_of "$second")" = "caffeinate -ims -t 1800" ]
	[ "$(state_files)" -eq 1 ]
}

@test "status: reports the current instance" {
	run_shared status
	[ "$output" = "Not caffeinated (shared, not tied to a session)" ]

	run_shared on 1h display
	local pid
	pid=$(pid_in "$output")

	run_shared status
	[ "$output" = "Caffeinated (pid $pid, 1h, display on; shared, not tied to a session)" ]
}

@test "off: stops the instance and is a no-op when nothing runs" {
	run_shared on
	local pid
	pid=$(pid_in "$output")

	run_shared off
	[ "$status" -eq 0 ]
	[ "$output" = "Decaffeinated (shared, not tied to a session)" ]
	wait_gone "$pid"

	run_shared off
	[ "$output" = "Not caffeinated (shared, not tied to a session)" ]
}

@test "session: caffeinate is tied to the claude process and exits with it" {
	in_session 'echo $$; "$CAFFEINE" on'
	[ "$status" -eq 0 ]
	local session_pid=${lines[0]} pid
	[[ ${lines[1]} == *"; session)" ]]
	pid=$(pid_in "${lines[1]}")
	wait_gone "$pid"
	[ -e "$STATE_DIR/$session_pid.state" ]

	run_shared status
	[ "$(state_files)" -eq 0 ]
}

@test "session: state is per session and status counts the others" {
	run_shared on 1h
	local shared_pid
	shared_pid=$(pid_in "$output")

	in_session '"$CAFFEINE" on; "$CAFFEINE" status; "$CAFFEINE" off; "$CAFFEINE" status'
	[[ ${lines[1]} == *"; session); 1 other active" ]]
	[ "${lines[2]}" = "Decaffeinated (session)" ]
	[ "${lines[3]}" = "Not caffeinated (session); 1 other active" ]
	alive "$shared_pid"
}

@test "off all: stops every session and the shared instance" {
	run_shared on
	local shared_pid
	shared_pid=$(pid_in "$output")

	in_session '"$CAFFEINE" on; "$CAFFEINE" off all'
	[ "${lines[1]}" = "Decaffeinated all (2 stopped)" ]
	wait_gone "$shared_pid"
	[ "$(state_files)" -eq 0 ]
}

@test "state: a recorded pid that is not caffeinate is pruned, never killed" {
	sleep 30 >/dev/null 2>&1 3>&- &
	local other=$!
	disown "$other"
	mkdir -p "$STATE_DIR"
	echo "$other pid $other; stale" >"$STATE_DIR/shared.state"

	run_shared off
	[ "$output" = "Not caffeinated (shared, not tied to a session)" ]
	alive "$other"
	[ "$(state_files)" -eq 0 ]
	kill "$other"
}

@test "args: rejects invalid off/status arguments and unknown commands" {
	run_shared off bogus
	[ "$status" -eq 1 ]
	[[ $output == "Invalid argument: bogus"* ]]

	run_shared status extra
	[ "$status" -eq 1 ]

	run_shared frobnicate
	[ "$status" -eq 1 ]
	[[ $output == Usage:* ]]
}

@test "help: prints usage" {
	run "$CAFFEINE" --help
	[ "$status" -eq 0 ]
	[[ $output == Usage:* ]]
}

@test "platform: refuses to run outside macOS" {
	local stub="$BATS_TEST_TMPDIR/stub"
	mkdir -p "$stub"
	printf '#!/bin/sh\necho Linux\n' >"$stub/uname"
	chmod +x "$stub/uname"

	PATH="$stub:$PATH" run "$CAFFEINE" status
	[ "$status" -eq 1 ]
	[ "$output" = "caffeine: macOS only (needs /usr/bin/caffeinate)" ]
}

@test "hook start keeps the session awake, hook stop releases it" {
	in_session '"$CAFFEINE" hook start'
	[ -z "$output" ]
	[ "$(state_files)" = 1 ]
	in_session '"$CAFFEINE" status'
	[[ $output == *auto* ]]
	in_session '"$CAFFEINE" hook stop'
	[ -z "$output" ]
	[ "$(state_files)" = 0 ]
}

@test "hook start does not replace a manual instance" {
	in_session '"$CAFFEINE" on 2h; "$CAFFEINE" hook start; "$CAFFEINE" status'
	[[ $output == *2h* ]]
	[[ $output != *auto* ]]
}

@test "hook stop does not stop a manual instance" {
	in_session '"$CAFFEINE" on 2h; "$CAFFEINE" hook stop; "$CAFFEINE" status'
	[[ $output == *"Caffeinated"* ]]
	[ "$(state_files)" = 1 ]
}

@test "hook rejects an unknown action" {
	in_session '"$CAFFEINE" hook nope; echo "rc=$?"'
	[[ $output == *"rc=1"* ]]
}
