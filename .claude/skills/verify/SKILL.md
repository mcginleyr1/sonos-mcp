---
name: verify
description: Check a sonos-mcp change by running the tests and driving the real MCP server over STDIO with JSON-RPC.
---

# Verify a change

sonos-mcp is an MCP server that speaks JSON-RPC on stdin/stdout and controls Sonos speakers over UPnP. A cloud session has no speakers and no multicast, so verify the protocol layer and the code that does not need a speaker. Never claim a speaker command works unless you saw a real speaker answer.

## 1. Install and run the checks

    bash scripts/check.sh

It runs `mix deps.get`, `mix compile --warnings-as-errors` and `mix test`. Elixir 1.19 or newer is required (`mix.exs`). All of it must pass before you go on.

## 2. Start the server and talk to it

The STDIO transport stops when stdin closes, so keep stdin open for a few seconds while you send requests. Write the output to a file, because logs go to stderr and replies to stdout:

    (printf '%s\n' \
      '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"verify","version":"0"}}}' \
      '{"jsonrpc":"2.0","method":"notifications/initialized"}' \
      '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' \
      '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"sonos_set_volume","arguments":{}}}'; \
      sleep 8) | mix run --no-halt > /tmp/verify.out 2>&1

Then read `/tmp/verify.out`.

Expected on a clean checkout:

- id 1 returns `serverInfo` with name `sonos-mcp`.
- id 2 returns the tool list (21 tools, see README).
- id 3 returns `{"error":{"code":-32602,"message":"speaker_name is required"}...}`. That is the "should fail" case: a bad call must give an error reply, not a crash or silence.

## 3. For every change

1. Find the tool or module you changed under `lib/sonos_mcp/mcp/tools/` or `lib/sonos_mcp/`.
2. Call that tool through step 2 with valid arguments and show the reply.
3. Call it again with something that should fail (missing argument, empty string, out-of-range volume, unknown speaker name) and show the error reply.
4. For pure helpers (`SOAP.build_envelope/3`, `XML.*`), add or extend a case in `test/sonos_mcp_test.exs` and show it pass and then fail when the code is broken.
5. Show the output in your final message. If a path needs a real speaker (anything that sends SOAP to port 1400), say that it was not run.

## Notes

- Speaker discovery sends SSDP multicast at startup and every few seconds. With no speakers on the network it logs nothing found. On a developer machine it finds the real speakers on that LAN, so do not call play, volume or group tools there unless you mean to change them.
- `SONOS_SPEAKERS` (comma-separated IPs) skips discovery (`lib/sonos_mcp/discovery.ex`). Do not set it to real addresses in a cloud session.
- `mix test` starts the application; the `Application sonos_mcp exited: shutdown` notice at the end is the STDIO transport seeing end of input and is expected.
