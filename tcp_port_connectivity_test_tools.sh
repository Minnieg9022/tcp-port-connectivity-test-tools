#!/usr/bin/env bash
# tcp_port_connectivity_test_tools.sh
#
# A small library for testing TCP port connectivity with a timeout.
#
# The library exposes two functions:
#
#   tcp_port_open <host> <port> [timeout_seconds]
#       Returns 0 if a TCP connection can be established within the timeout,
#       non-zero otherwise. The default timeout is 2 seconds.
#
#   tcp_port_open_quiet <host> <port> [timeout_seconds]
#       Same as above, but suppresses the diagnostic message on failure.
#
# Implementation note: we use bash's /dev/tcp pseudo-device rather than
# netcat or nc. This keeps the library dependency-free (coreutils + bash
# builtins only) and works in minimal containers. The trade-off is that
# /dev/tcp is a bash-specific feature; this library will not work under
# POSIX sh or dash.

# Guard against double-sourcing.
if [[ -n "${TCP_PORT_CONNECTIVITY_TEST_TOOLS_SH:-}" ]]; then
    return 0
fi
TCP_PORT_CONNECTIVITY_TEST_TOOLS_SH=1

# tcp_port_open <host> <port> [timeout_seconds]
#
# Attempts to open a TCP connection to <host>:<port>. Uses `timeout` to
# enforce the deadline because bash's /dev/tcp has no built-in timeout
# support. Returns 0 on success, 1 on failure. Prints a short diagnostic
# to stderr on failure.
#
tcp_port_open() {
    local host="${1:-}"
    local port="${2:-}"
    local timeout_seconds="${3:-2}"

    if [[ -z "$host" || -z "$port" ]]; then
        printf 'tcp_port_open: usage: tcp_port_open <host> <port> [timeout_seconds]\n' >&2
        return 2
    fi

    # Validate timeout is a positive integer. We deliberately reject floats
    # because `timeout` accepts them but the error reporting gets confusing.
    if ! [[ "$timeout_seconds" =~ ^[0-9]+$ ]] || (( timeout_seconds == 0 )); then
        printf 'tcp_port_open: timeout must be a positive integer, got: %s\n' "$timeout_seconds" >&2
        return 2
    fi

    # Validate port range. Ports are 1-65535 in TCP.
    if ! [[ "$port" =~ ^[0-9]+$ ]] || (( port < 1 || port > 65535 )); then
        printf 'tcp_port_open: port must be an integer in 1..65535, got: %s\n' "$port" >&2
        return 2
    fi

    # `timeout` sends SIGTERM after the deadline. We don't use --preserve-status
    # because we only care whether the connection succeeded, not the exact
    # signal. A successful connection causes bash to close the fd immediately
    # after the redirection, so `timeout` returns 0.
    if timeout "$timeout_seconds" bash -c "exec 3<>/dev/tcp/$host/$port" 2>/dev/null; then
        return 0
    fi

    printf 'tcp_port_open: cannot connect to %s:%s within %s second(s)\n' \
        "$host" "$port" "$timeout_seconds" >&2
    return 1
}

# tcp_port_open_quiet <host> <port> [timeout_seconds]
#
# Same as tcp_port_open but does not print a diagnostic message on failure.
# Useful when the caller wants to test many ports and only report the
# failures that matter.
#
tcp_port_open_quiet() {
    local host="${1:-}"
    local port="${2:-}"
    local timeout_seconds="${3:-2}"

    if [[ -z "$host" || -z "$port" ]]; then
        printf 'tcp_port_open_quiet: usage: tcp_port_open_quiet <host> <port> [timeout_seconds]\n' >&2
        return 2
    fi

    if ! [[ "$timeout_seconds" =~ ^[0-9]+$ ]] || (( timeout_seconds == 0 )); then
        printf 'tcp_port_open_quiet: timeout must be a positive integer, got: %s\n' "$timeout_seconds" >&2
        return 2
    fi

    if ! [[ "$port" =~ ^[0-9]+$ ]] || (( port < 1 || port > 65535 )); then
        printf 'tcp_port_open_quiet: port must be an integer in 1..65535, got: %s\n' "$port" >&2
        return 2
    fi

    if timeout "$timeout_seconds" bash -c "exec 3<>/dev/tcp/$host/$port" 2>/dev/null; then
        return 0
    fi

    return 1
}
