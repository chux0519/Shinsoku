#!/usr/bin/env python3
"""Builds a Shinsoku provider setup link (provider-import-01).

    python3 tool/provider_link.py config.json [--scheme shinsoku|shinsoku-dev]

config.json is the link JSON (docs/iterations/provider-import-01/PLAN.md):

    {"label": "Example relay",
     "asr": {"provider": "soniox", "url": "wss://example-relay.net/soniox-rt/transcribe-websocket",
             "key_env": "RELAY_KEY", "model": "stt-rt-v6"},
     "polish": {"base": "https://example-relay.net/dashscope/compatible-mode/v1",
                "key_env": "RELAY_KEY", "model": "qwen-flash"}}

A block takes its key from "key" or from the environment variable named by "key_env" (keeps keys out of the
file). `v` defaults to 1. The link goes to stdout and is the only place the key is printed; errors never
include a key. Checks the same rules as the app (wss:// / https:// with a host, provider, 8 KB).
"""
import argparse
import base64
import json
import os
import sys
from urllib.parse import urlparse

MAX_LINK = 8 * 1024


def fail(message):
    print(f"provider_link: {message}", file=sys.stderr)
    sys.exit(2)


def check_url(value, scheme, where):
    if not value:
        return
    parsed = urlparse(value)
    if parsed.scheme.lower() != scheme or not parsed.hostname or parsed.username or parsed.password:
        fail(f"{where} must be a {scheme}:// URL with a host")


def block(raw, name, url_field, scheme, fields):
    if raw is None:
        return None
    if not isinstance(raw, dict):
        fail(f"{name} must be an object")
    out = {}
    for field in fields:
        value = raw.get(field)
        if value is not None:
            if not isinstance(value, str):
                fail(f"{name}.{field} must be a string")
            out[field] = value.strip()
    env = raw.get("key_env")
    if env:
        if "key" in out:
            fail(f"{name}: give key or key_env, not both")
        value = os.environ.get(env, "").strip()
        if not value:
            fail(f"{name}.key_env: environment variable {env} is empty")
        out["key"] = value
    check_url(out.get(url_field, ""), scheme, f"{name}.{url_field}")
    return out


def build(config, scheme):
    if not isinstance(config, dict):
        fail("config must be a JSON object")
    payload = {"v": config.get("v", 1)}
    if config.get("label"):
        payload["label"] = str(config["label"])
    asr = block(config.get("asr"), "asr", "url", "wss", ["provider", "url", "key", "model"])
    if asr is not None:
        if asr.get("provider") not in ("soniox", "bailian"):
            fail("asr.provider must be soniox or bailian")
        payload["asr"] = asr
    polish = block(config.get("polish"), "polish", "base", "https", ["base", "key", "model"])
    if polish:
        payload["polish"] = polish
    if "asr" not in payload and "polish" not in payload:
        fail("nothing to set: give asr and/or polish")
    data = json.dumps(payload, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    encoded = base64.urlsafe_b64encode(data).decode("ascii").rstrip("=")
    link = f"{scheme}://setup?c={encoded}"
    if len(link) > MAX_LINK:
        fail(f"link is {len(link)} characters; the limit is {MAX_LINK}")
    return link


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("config", help="link JSON file")
    parser.add_argument("--scheme", default="shinsoku", choices=["shinsoku", "shinsoku-dev"],
                        help="shinsoku = App Store / TestFlight build, shinsoku-dev = dev build")
    args = parser.parse_args()
    try:
        with open(args.config, encoding="utf-8") as f:
            config = json.load(f)
    except (OSError, json.JSONDecodeError) as error:
        fail(f"cannot read {args.config}: {type(error).__name__}")
    print(build(config, args.scheme))


if __name__ == "__main__":
    main()
