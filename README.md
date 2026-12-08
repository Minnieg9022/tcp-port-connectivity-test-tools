# tcp-port-connectivity-test-tools

A small bash library that tests whether a TCP connection can be established to a host and port within a timeout.

## Usage

Source the library and call `tcp_port_open` or `tcp_port_open_quiet`:

```bash
source ./tcp_port_connectivity_test_tools.sh

if tcp_port_open example.com 443 3; then
    echo "port is open"
else
    echo "port is closed or unreachable"
fi

# Quiet variant for scripting loops.
tcp_port_open_quiet 10.0.0.5 22 1 || echo "ssh not reachable"
```

Both functions accept `<host> <port> [timeout_seconds]`. The default timeout is 2 seconds. They return `0` when the connection succeeds, `1` when it fails, and `2` for invalid arguments (missing host, non-numeric port, port outside 1..65535, non-positive timeout).

## Why this exists

Checking TCP reachability from a shell script usually means pulling in `nc` or `netcat`, which is not always installed in minimal containers. This library uses bash's `/dev/tcp` pseudo-device instead, so the only requirements are bash and coreutils. The trade-off is portability: `/dev/tcp` is a bash extension, so the library will not work under `dash` or POSIX `sh`. If you need POSIX compatibility, this is not the library for you.

The timeout is enforced with the `timeout` command rather than a bash builtin because `/dev/tcp` has no native timeout support. This means the library depends on coreutils, which is present in essentially every Linux container.

## The awkward edge

`/dev/tcp` connections are not subject to a connect timeout in bash itself, so a host that silently drops packets will block until the `timeout` command kills the subshell. That is why the timeout parameter exists and why the default is deliberately short. If you are probing many hosts, pass a small timeout explicitly.

## Testing

Run the test suite with:

```bash
bash test_tcp_port_connectivity_test_tools.sh
```

The tests cover argument validation and failure paths. They do not assert on an open port because the test container has no guaranteed listener; asserting on one would make the suite flaky.
