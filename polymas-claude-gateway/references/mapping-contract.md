# Anthropic-to-OpenAI tool mapping contract

This reference is protocol-oriented: the client may add new tools, so mapping must be generic rather than keyed to known tool names.

## Request mapping

| Anthropic Messages input | OpenAI Chat Completions input |
| --- | --- |
| `system` string or blocks | `system` message(s) |
| user/assistant text blocks | `user`/`assistant` messages with text content |
| assistant `tool_use` block | assistant `tool_calls[]` item with `id`, `type: function`, function name, and JSON-stringified input |
| user `tool_result` block | `tool` message with matching `tool_call_id` and text/JSON content |
| `tools[].name` | `tools[].function.name` |
| `tools[].description` | `tools[].function.description` |
| `tools[].input_schema` | `tools[].function.parameters` |
| `max_tokens` | the gateway's documented output-token field |

The tool call ID is the join key. Never regenerate it between the assistant call and the later tool result. Preserve messages in chronological order; a tool result without its preceding assistant tool call is invalid to many gateways.

## Response mapping

| OpenAI response | Anthropic response |
| --- | --- |
| assistant text | `content_block` of type `text` |
| `tool_calls[].id` | `content_block.id` for `tool_use` |
| `tool_calls[].function.name` | `tool_use.name` |
| function arguments JSON string | parsed `tool_use.input` object |
| `finish_reason: tool_calls` | `stop_reason: tool_use` |
| normal completion | `stop_reason: end_turn` |

Parse function arguments once. If invalid JSON is returned, surface a bounded gateway error instead of issuing an empty object that causes a destructive or looping tool call.

## Schema compatibility

Some enterprise OpenAI gateways advertise tool support but validate only a restricted JSON Schema subset. Start with a function whose parameters are a simple object. If that works, sanitize client schemas conservatively:

1. Keep `type`, `properties`, `required`, `items`, descriptions, and basic primitive constraints.
2. Remove unsupported `$ref`, `$defs`, `allOf`, `anyOf`, `oneOf`, `not`, and dialect declarations only where the gateway error demonstrates they fail.
3. Do not turn a required object into an empty object merely to suppress validation errors.

## Tool choice

Use automatic selection for the compatibility baseline. Gateway support for `required`, `none`, or a forced named function varies; test each separately before translating it. Do not assume an OpenAI-shaped endpoint accepts all OpenAI tool-choice variants.

## Logging boundary

Safe diagnostic fields are: request time, model ID, tool count, tool name, argument key names, result character count, HTTP status, and stop reason. Do not log credentials, complete arguments, file content, prompt content, or tool-result bodies.
