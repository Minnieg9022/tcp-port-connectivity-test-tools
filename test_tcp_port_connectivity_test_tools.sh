#!/usr/bin/env bash
# test_tcp_port_connectivity_test_tools.sh
#
# Tests for tcp_port_connectivity_test_tools.sh.
# Run with: bash test_tcp_port_connectivity_test_tools.sh

set -euo pipefail

# Source the library under test. Use a path relative to this script so the
# test works from any working directory.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=tcp_port_connectivity_test_tools.sh
source "$SCRIPT_DIR/tcp_port_connectivity_test_tools.sh"

# Simple TAP-like assert_eq: compares expected vs actual and exits non-zero
# on failure. Prints a TAP line for each assertion.
assert_eq() {
    local expected="$1"
    local actual="$2"
    local message="$3"
    if [[ "$expected" == "$actual" ]]; then
        printf 'ok - %s\n' "$message"
    else
        printf 'not ok - %s\n' "$message"
        printf '  expected: %s\n' "$expected"
        printf '  actual:   %s\n' "$actual"
        exit 1
    fi
}

# Helper: run a function and capture its exit status without `set -e`
# aborting the test. Usage: run_and_capture <function> <args...>
run_and_capture() {
    local status=0
    "$@" >/dev/null 2>&1 || status=$?
    printf '%s' "$status"
}

# ---------------------------------------------------------------------------
# Argument validation tests. These do not require any network access.
# ---------------------------------------------------------------------------

# Missing host and port should return 2 (usage error).
assert_eq "2" "$(run_and_capture tcp_port_open)" "tcp_port_open with no args returns 2"
assert_eq "2" "$(run_and_capture tcp_port_open '127.0.0.1')" "tcp_port_open with only host returns 2"
assert_eq "2" "$(run_and_capture tcp_port_open_quiet)" "tcp_port_open_quiet with no args returns 2"

# Non-numeric timeout should return 2.
assert_eq "2" "$(run_and_capture tcp_port_open '127.0.0.1' '80' 'abc')" "tcp_port_open with non-numeric timeout returns 2"
assert_eq "2" "$(run_and_capture tcp_port_open '127.0.0.1' '80' '0')" "tcp_port_open with zero timeout returns 2"
assert_eq "2" "$(run_and_capture tcp_port_open_quiet '127.0.0.1' '80' 'abc')" "tcp_port_open_quiet with non-numeric timeout returns 2"

# Out-of-range ports should return 2.
assert_eq "2" "$(run_and_capture tcp_port_open '127.0.0.1' '0')" "tcp_port_open with port 0 returns 2"
assert_eq "2" "$(run_and_capture tcp_port_open '127.0.0.1' '65536')" "tcp_port_open with port 65536 returns 2"
assert_eq "2" "$(run_and_capture tcp_port_open_quiet '127.0.0.1' '0')" "tcp_port_open_quiet with port 0 returns 2"
assert_eq "2" "$(run_and_capture tcp_port_open_quiet '127.0.0.1' '70000')" "tcp_port_open_quiet with port 70000 returns 2"

# Non-numeric port should return 2.
assert_eq "2" "$(run_and_capture tcp_port_open '127.0.0.1' 'http')" "tcp_port_open with non-numeric port returns 2"
assert_eq "2" "$(run_and_capture tcp_port_open_quiet '127.0.0.1' 'http')" "tcp_port_open_quiet with non-numeric port returns 2"

# ---------------------------------------------------------------------------
# Connectivity tests. These use a short timeout so the suite stays fast.
# We test against a port that is almost certainly closed on localhost.
# We do NOT test against an open port because we cannot guarantee one exists
# in the test container without opening a listener ourselves, which would
# make the test non-deterministic and dependent on the environment.
# ---------------------------------------------------------------------------

# Connecting to a closed port on localhost should fail with return code 1.
# Port 1 is privileged and almost never listening.
assert_eq "1" "$(run_and_capture tcp_port_open '127.0.0.1' '1' '1')" "tcp_port_open to closed port returns 1"
assert_eq "1" "$(run_and_capture tcp_port_open_quiet '127.0.0.1' '1' '1')" "tcp_port_open_quiet to closed port returns 1"

# Connecting to an invalid host should fail with return code 1.
# We use a host in the reserved .invalid TLD which will never resolve.
assert_eq "1" "$(run_and_capture tcp_port_open 'nonexistent.invalid' '80' '1')" "tcp_port_open to invalid host returns 1"
assert_eq "1" "$(run_and_capture tcp_port_open_quiet 'nonexistent.invalid' '80' '1')" "tcp_port_open_quiet to invalid host returns 1"

# ---------------------------------------------------------------------------
# Output behaviour tests.
# ---------------------------------------------------------------------------

# tcp_port_open should print a diagnostic on failure; tcp_port_open_quiet
# should not. We capture stderr to verify.
stderr_output="$(tcp_port_open '127.0.0.1' '1' '1' 2>&1 >/dev/null || true)"
if [[ -n "$stderr_output" ]]; then
    printf 'ok - tcp_port_open prints diagnostic on failure\n'
else
    printf 'not ok - tcp_port_open prints diagnostic on failure\n'
    exit 1
fi

stderr_output="$(tcp_port_open_quiet '127.0.0.1' '1' '1' 2>&1 >/dev/null || true)"
if [[ -z "$stderr_output" ]]; then
    printf 'ok - tcp_port_open_quiet prints nothing on failure\n'
else
    printf 'not ok - tcp_port_open_quiet prints nothing on failure\n'
    printf '  unexpected output: %s\n' "$stderr_output"
    exit 1
fi

printf '\nAll tests passed.\n'
