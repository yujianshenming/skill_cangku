#!/usr/bin/env python3
"""Non-secret acceptance checks for an Anthropic-compatible local bridge."""

from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.error
import urllib.request

TOOL_PROMPT = "Call the Read tool exactly once. Set file_path exactly to C:\\check.txt. Do not answer with text before the tool call."


def request(base_url: str, api_key: str, payload: dict) -> tuple[int, dict | str]:
    data = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request(f"{base_url.rstrip('/')}/v1/messages", data=data, method="POST", headers={"content-type": "application/json", "x-api-key": api_key, "anthropic-version": "2023-06-01"})
    try:
        with urllib.request.urlopen(req, timeout=60) as response:
            return response.status, json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        return exc.code, "HTTP error body redacted"
    except urllib.error.URLError:
        return 0, "Network error details redacted"


def text_payload(model: str) -> dict:
    return {"model": model, "max_tokens": 32, "messages": [{"role": "user", "content": "Reply with exactly bridge-ok."}]}


def read_tool_payload(model: str) -> dict:
    return {"model": model, "max_tokens": 64, "messages": [{"role": "user", "content": TOOL_PROMPT}], "tools": [{"name": "Read", "description": "Read a file.", "input_schema": {"type": "object", "properties": {"file_path": {"type": "string"}}, "required": ["file_path"]}}], "tool_choice": {"type": "auto"}}


def first_tool_use(message: dict) -> dict | None:
    return next((b for b in message.get("content", []) if b.get("type") == "tool_use"), None)


def summarize(status: int, response: dict | str) -> str:
    return f"HTTP {status}, stop_reason={response.get('stop_reason')}" if isinstance(response, dict) else f"HTTP {status}: {response}"


def stream_events(base_url: str, api_key: str, model: str) -> tuple[int, set[str] | str]:
    payload = text_payload(model)
    payload["stream"] = True
    req = urllib.request.Request(f"{base_url.rstrip('/')}/v1/messages", data=json.dumps(payload).encode("utf-8"), method="POST", headers={"content-type": "application/json", "x-api-key": api_key, "anthropic-version": "2023-06-01", "accept": "text/event-stream"})
    try:
        with urllib.request.urlopen(req, timeout=60) as response:
            events: set[str] = set()
            for raw_line in response:
                line = raw_line.decode("utf-8", errors="replace").strip()
                if line.startswith("event:"):
                    events.add(line.partition(":")[2].strip())
            return response.status, events
    except urllib.error.HTTPError as exc:
        return exc.code, "HTTP error body redacted"
    except urllib.error.URLError:
        return 0, "Network error details redacted"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base-url", required=True)
    parser.add_argument("--api-key-env", default="POLYMAS_API_KEY")
    parser.add_argument("--sonnet", required=True)
    parser.add_argument("--opus", required=True)
    parser.add_argument("--read-file")
    args = parser.parse_args()
    api_key = os.environ.get(args.api_key_env)
    if not api_key:
        print(f"FAIL: set {args.api_key_env} from an approved secret source.")
        return 2
    passed = True
    for model in (args.sonnet, args.opus):
        status, response = request(args.base_url, api_key, text_payload(model))
        ok = status == 200 and isinstance(response, dict) and response.get("stop_reason") == "end_turn"
        print(f"{'PASS' if ok else 'FAIL'} text model={model}: {summarize(status, response)}")
        passed = passed and ok
    status, events = stream_events(args.base_url, api_key, args.sonnet)
    stream_ok = status == 200 and isinstance(events, set) and {"message_start", "message_stop"}.issubset(events)
    print(f"{'PASS' if stream_ok else 'FAIL'} stream model={args.sonnet}: HTTP {status}, events={','.join(sorted(events)) if isinstance(events, set) else events}")
    passed = passed and stream_ok
    status, response = request(args.base_url, api_key, read_tool_payload(args.sonnet))
    tool_use = first_tool_use(response) if isinstance(response, dict) else None
    tool_ok = status == 200 and bool(tool_use and tool_use.get("id")) and isinstance(tool_use.get("input") if tool_use else None, dict) and bool((tool_use or {}).get("input", {}).get("file_path"))
    print(f"{'PASS' if tool_ok else 'FAIL'} tool-call: {summarize(status, response)}")
    passed = passed and tool_ok
    if tool_ok and isinstance(response, dict) and tool_use:
        result_meta = "read completed"
        if args.read_file:
            try: result_meta = f"read completed; byte_count={os.path.getsize(args.read_file)}"
            except OSError:
                print("FAIL tool-result: supplied --read-file is not accessible.")
                return 1
        status, final = request(args.base_url, api_key, {"model": args.sonnet, "max_tokens": 64, "messages": [{"role": "user", "content": TOOL_PROMPT}, {"role": "assistant", "content": response["content"]}, {"role": "user", "content": [{"type": "tool_result", "tool_use_id": tool_use["id"], "content": result_meta}]}], "tools": read_tool_payload(args.sonnet)["tools"]})
        final_tool = first_tool_use(final) if isinstance(final, dict) else None
        final_text = any(b.get("type") == "text" and bool(b.get("text", "").strip()) for b in (final.get("content", []) if isinstance(final, dict) else []))
        final_ok = status == 200 and isinstance(final, dict) and final.get("stop_reason") == "end_turn" and final_tool is None and final_text
        print(f"{'PASS' if final_ok else 'FAIL'} tool-result round-trip: {summarize(status, final)}")
        passed = passed and final_ok
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
