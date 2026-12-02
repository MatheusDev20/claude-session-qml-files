#!/usr/bin/env python3
"""Print Claude plan usage (5h session + weekly) for each local Claude Code account.

Accounts are found automatically: every ~/.claude-<name>/.credentials.json
becomes an account called <name> (e.g. ~/.claude-work -> "work").
Override with CLAUDE_USAGE_ACCOUNTS="work:~/.claude-work,personal:~/.claude-personal".

Uses the OAuth token Claude Code stores locally and the same endpoint that
Claude Code's /usage reads. Never prints or modifies the token.

Output (one line of JSON):
  {"accounts": [{"name": "work", "ok": true, "plan": "max",
                 "five_hour": {"pct": 42.0, "resets_at": "..."},
                 "seven_day": {...}, "seven_day_opus": {...}|null,
                 "seven_day_sonnet": {...}|null},
                {"name": "personal", "ok": false, "error": "..."}]}
"""
import glob
import json
import os
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor

URL = "https://api.anthropic.com/api/oauth/usage"
HOME = os.path.expanduser("~")


def discover_accounts():
    env = os.environ.get("CLAUDE_USAGE_ACCOUNTS", "").strip()
    if env:
        out = []
        for item in env.split(","):
            name, _, path = item.partition(":")
            out.append((name.strip(), os.path.expanduser(path.strip())))
        return out
    out = []
    for cred in sorted(glob.glob(os.path.join(HOME, ".claude-*", ".credentials.json"))):
        d = os.path.dirname(cred)
        out.append((os.path.basename(d)[len(".claude-"):], d))
    if not out and os.path.isfile(os.path.join(HOME, ".claude", ".credentials.json")):
        out.append(("default", os.path.join(HOME, ".claude")))
    return out


def window(raw):
    if not isinstance(raw, dict) or raw.get("utilization") is None:
        return None
    return {"pct": float(raw["utilization"]), "resets_at": raw.get("resets_at")}


def fetch(name, config_dir):
    res = {"name": name, "ok": False}
    try:
        with open(os.path.join(config_dir, ".credentials.json")) as f:
            oauth = json.load(f).get("claudeAiOauth") or {}
        token = oauth.get("accessToken")
        if not token:
            raise RuntimeError("not logged in")
        res["plan"] = oauth.get("subscriptionType")
        exp = oauth.get("expiresAt") or 0  # ms epoch
        if exp and exp / 1000 < time.time():
            raise RuntimeError(f"token expired, run claude-{name} once to refresh")
        req = urllib.request.Request(URL, headers={
            "Authorization": f"Bearer {token}",
            "anthropic-beta": "oauth-2025-04-20",
            "Content-Type": "application/json",
            "User-Agent": "claude-usage-bar/1.0",
        })
        with urllib.request.urlopen(req, timeout=15) as r:
            data = json.load(r)
        res.update({
            "ok": True,
            "five_hour": window(data.get("five_hour")),
            "seven_day": window(data.get("seven_day")),
            "seven_day_opus": window(data.get("seven_day_opus")),
            "seven_day_sonnet": window(data.get("seven_day_sonnet")),
        })
    except urllib.error.HTTPError as e:
        res["error"] = f"HTTP {e.code}"
    except Exception as e:
        res["error"] = str(e)[:120]
    return res


def main():
    accounts = discover_accounts()
    with ThreadPoolExecutor(max_workers=max(1, len(accounts))) as ex:
        results = list(ex.map(lambda a: fetch(*a), accounts))
    print(json.dumps({"fetched_at": int(time.time()), "accounts": results}), flush=True)


if __name__ == "__main__":
    main()
