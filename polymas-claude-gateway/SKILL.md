---
name: polymas-claude-gateway
description: Adapt and verify a company OpenAI-compatible API gateway for Anthropic-compatible clients, including Claude Code and CCSwitch. Use when text calls work but tools fail, loop, hang, return 500s, or model aliases need a stable local gateway.
---

# Polymas Claude Gateway

Use this skill to make an enterprise OpenAI-compatible endpoint reliable for an Anthropic-compatible coding client. It treats tool calling as a protocol bridge, not a model-name substitution: requests, schema dialects, tool-call IDs, tool results, streaming events, and the real client workflow must all be verified.

Never put API keys in source files, Skill files, command history, logs, screenshots, or Git commits. Read credentials from the user-approved secret store or process environment only.

## Success criteria

Finish only when all of the following pass:

1. The exact requested model IDs complete a simple text request.
2. A minimal `Read`-style tool call is returned with an ID and valid JSON arguments.
3. Feeding its tool result back produces a final answer, rather than another identical call.
4. The real client reads both a normal project file and a Unicode-path file in a fresh conversation.
5. Streaming finishes with a normal end-turn event; no secret or file contents appear in proxy logs.

## Workflow

### 1. Establish the real contract before changing configuration

Collect, without exposing the key:

- Gateway base URL and required authentication headers.
- Exact upstream model IDs (test these exact strings; do not infer from similar names).
- The client endpoint and protocol it expects: OpenAI-compatible or Anthropic Messages.
- Current local proxy, CCSwitch, and client configuration, plus recent bounded error logs.

Run a direct text probe for every requested model. Then run a minimal OpenAI tool probe using `tool_choice: "auto"`. Do not force a named tool unless the gateway has explicitly passed that capability. A text-only success proves neither tools nor streaming.

For an Anthropic-compatible local gateway, run the bundled verifier only after the approved secret store or process launcher has injected the credential environment variable. Do not type a key assignment into an interactive shell or place a key on the command line:

```powershell
python "$env:USERPROFILE\.codex\skills\polymas-claude-gateway\scripts\verify_gateway.py" `
  --base-url 'http://127.0.0.1:8787' `
  --sonnet 'claude-sonnet-4-6' `
  --opus 'claude-opus-4-8' `
  --read-file 'C:\path\to\a\small\unicode-named-file.txt'
```

### 2. Bridge the protocols precisely

Read [the mapping contract](references/mapping-contract.md) before implementing or reviewing a mapper. Preserve message order, `tool_use` IDs, `tool_call_id`s, and tool-result status. Convert Anthropic `input_schema` to OpenAI function `parameters`; sanitize it to the subset the upstream accepts.

Do not hand-map every built-in tool name. A generic mapper that preserves arbitrary tool names, IDs, and JSON arguments is safer and supports future client tools automatically.

If complex client schemas are rejected, reduce them rather than guessing:

- Retain object `type`, `properties`, `required`, `items`, `description`, and primitive constraints the gateway accepts.
- Remove unsupported composition, reference, or dialect-specific keywords only after recording the gateway error.
- Preserve enough required fields for the tool to be callable.

For streamed responses, translate the lifecycle, not only final text. Emit an Anthropic message start, content/tool blocks, deltas, and a normal message stop. Buffering a complete upstream response is acceptable for correctness if token-by-token translation is not dependable; do not emit malformed partial tool JSON.

Before exposing a new bridge, bind it to `127.0.0.1` unless remote access is explicitly required, then verify its local health endpoint or a text probe. Record the launcher, listening port, and stop/restart command in the user-approved runbook; do not make it a background service without that approval.

### 3. Optional runtime integration: configure the client only after the bridge passes

For CCSwitch/Claude Code, add or update a dedicated provider rather than overwriting unrelated providers:

- Endpoint: the local Anthropic-compatible bridge (for example `http://127.0.0.1:8787`).
- API format: Anthropic Messages/native Anthropic.
- Sonnet mapping: `claude-sonnet-4-6`.
- Opus mapping: `claude-opus-4-8`.

[CHECKPOINT: configuration write] Before changing CCSwitch, a client settings file, or PATH, export/copy the current provider configuration to a timestamped file under a user-approved backup directory and state the proposed changed fields. Ask the user for confirmation immediately before the write unless they have already authorized this exact configuration change. If the bridge test has not passed, stop here and preserve the existing configuration. To roll back, restore that saved provider configuration and restart the client.

Do not claim success from the model label shown in the UI: run a real invocation. If the `claude` command is not found, locate the installed launcher and either use its full path for the test or add only its parent directory to the user-level PATH. Open a new terminal, run `claude --version`, and keep the prior PATH value in the backup.

### 4. Run the regression sequence

Use a fresh client session (`/clear` in a terminal client) so an old malformed tool transcript cannot keep retrying. Execute:

1. A short text request with Sonnet, then Opus.
2. Read a project file and return its first non-empty line.
3. Read a file whose path contains Chinese or other Unicode characters.
4. Request a harmless tool action that returns structured content.
5. Inspect bridge logs: one tool call, one matching tool result, then an end turn.

Use `references/test-prompts.md` as the repeatable acceptance suite. If a request loops, stop it first; then collect one request/response trace with payload values redacted. Repeated `Read` calls normally mean that the model did not receive a valid tool result, not that the file path is wrong.

## Diagnosis guide

| Symptom | Likely cause | Fix and verification |
| --- | --- | --- |
| `claude` is not recognized | Launcher directory is absent from PATH | Locate launcher, repair user PATH, open a new terminal, run `claude --version`. |
| Text works, tools return 500 | Upstream rejects the client's full JSON Schema dialect | Send sanitized function parameters and retest minimal `auto` tool call. |
| Same tool repeats forever | Tool call ID/result role/content was dropped or malformed | Preserve ID end-to-end; return `role: tool` with `tool_call_id`; verify final end turn. |
| Tool arguments are empty | Partial/escaped JSON was emitted as a tool block | Buffer until valid JSON, parse once, then emit the tool block. |
| Model label works but requests fail | Alias does not exist upstream or provider endpoint uses wrong protocol | Probe exact upstream ID and verify the provider uses the bridge with Anthropic format. |
| File reads fail only for Chinese paths | Path was altered by encoding/escaping or old context is retrying | Test exact Unicode path in a fresh session and log argument keys only. |
| Bridge port is occupied or health check fails | Another process owns the port or bridge did not start | Do not repoint the provider; identify the listener, use the documented free port, then rerun probes. |
| Backup/export fails | Configuration location or access is wrong | Stop before writing; choose a user-approved writable backup directory and verify the saved file exists. |
| Exact model probe returns authorization/permission error | Key scope, service header, or model entitlement is missing | Preserve only status/category, ask the gateway administrator for the required entitlement, and do not substitute a model name. |

## Security and handoff

Keep logs to timestamps, model IDs, tool names, argument keys, result length, response status, and stop reason. Redact authorization headers, keys, request bodies, file contents, and tool-result text. At handoff, report the model IDs, active provider name, endpoint protocol, regression results, and the precise remaining blocker if any.

[STOP] If a model/text probe, minimal tool probe, or tool-result round trip fails, do not switch the production provider. Preserve the redacted trace and report the exact failed stage instead of applying speculative rewrites.
