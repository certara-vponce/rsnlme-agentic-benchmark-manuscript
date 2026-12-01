#!/usr/bin/env python3
"""
Token-usage accounting for an agentic Claude Code project.

Reads the current Claude Code session transcript (one JSONL file per session under
~/.claude/projects/<encoded-project>/) and tallies token usage, then maintains a
project-level ledger so you have a running account across all sessions / days.

Invoked by .claude/scripts/append_token_row.ps1 (and by hand at end of session), e.g.:
    python3 .claude/scripts/token_usage.py \
        --session ${CLAUDE_CODE_SESSION_ID}   # optional; this is also the built-in default

Outputs (created/updated under Claude_project_documentation/logs/):
    token-usage.csv          append-only audit log, one row per handoff
    token-usage.json         authoritative map session_id -> latest totals (deduped)
    token-usage-summary.md   human-readable cumulative summary

Notes
- Tokens are summed per assistant record from the transcript's `usage` block.
- Cost is intentionally NOT computed here: rates differ by model and subscription tier.
- Safe to run more than once per session: the JSON map is keyed by session id, so the
  cumulative total never double-counts a re-run handoff.
"""

import argparse
import csv
import datetime as dt
import json
import os
import re
from pathlib import Path

RATES = None

USAGE_KEYS = {
    "input":        ["input_tokens"],
    "output":       ["output_tokens"],
    "cache_create": ["cache_creation_input_tokens"],
    "cache_read":   ["cache_read_input_tokens"],
}


def find_current_session(projects_dir: Path) -> str:
    """Auto-detect the live session when no id is supplied.

    Claude Code stores one transcript per session as
    <projects_dir>/<encoded-cwd>/<session-id>.jsonl, where <encoded-cwd> is the
    working-directory path with every non-alphanumeric char replaced by '-'. The
    session being actively written is the newest-modified .jsonl in that folder.
    Falls back to the newest .jsonl across all projects if the encoded folder is
    not found (e.g. the script was run from a different cwd).
    """
    if not projects_dir.exists():
        return ""
    enc = re.sub(r"[^A-Za-z0-9]", "-", str(Path.cwd().resolve()))
    proj_dir = projects_dir / enc
    search_dir = proj_dir if proj_dir.exists() else projects_dir
    files = list(search_dir.glob("**/*.jsonl"))
    if not files:
        return ""
    newest = max(files, key=lambda f: f.stat().st_mtime)
    return newest.stem


def find_transcript(session_id: str, projects_dir: Path):
    if not projects_dir.exists():
        return None
    exact = list(projects_dir.glob(f"**/{session_id}.jsonl"))
    if exact:
        return exact[0]
    loose = list(projects_dir.glob(f"**/*{session_id}*.jsonl"))
    return loose[0] if loose else None


def _extract_usage(record: dict):
    for container in (record,
                      record.get("message", {}) if isinstance(record.get("message"), dict) else {}):
        usage = container.get("usage")
        if isinstance(usage, dict):
            return usage
    return None


def tally_session(transcript: Path) -> dict:
    totals = {"input": 0, "output": 0, "cache_create": 0, "cache_read": 0}
    model = None
    with transcript.open("r", encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            try:
                rec = json.loads(line)
            except json.JSONDecodeError:
                continue
            usage = _extract_usage(rec)
            if usage:
                for field, keys in USAGE_KEYS.items():
                    for k in keys:
                        if k in usage and isinstance(usage[k], int):
                            totals[field] += usage[k]
            msg = rec.get("message", {})
            if isinstance(msg, dict) and msg.get("model"):
                model = msg["model"]
    totals["total"] = sum(totals[f] for f in ("input", "output", "cache_create", "cache_read"))
    totals["model"] = model or "unknown"
    return totals


def main() -> None:
    ap = argparse.ArgumentParser()
    # Claude Code sets CLAUDE_CODE_SESSION_ID. Without it the call falls through to
    # find_current_session() -> "newest transcript in the folder", which is WRONG for parallel
    # sessions sharing a project directory (counts are cross-attributed). CLAUDE_SESSION_ID
    # is kept as a fallback.
    ap.add_argument("--session",      default=(os.environ.get("CLAUDE_CODE_SESSION_ID")
                                               or os.environ.get("CLAUDE_SESSION_ID", "")))
    ap.add_argument("--projects-dir", default=str(Path.home() / ".claude" / "projects"))
    ap.add_argument("--logs-dir",     default="Claude_project_documentation/logs")
    args = ap.parse_args()

    logs = Path(args.logs_dir)
    logs.mkdir(parents=True, exist_ok=True)
    csv_path     = logs / "token-usage.csv"
    json_path    = logs / "token-usage.json"
    summary_path = logs / "token-usage-summary.md"

    projects_dir = Path(args.projects_dir).expanduser()
    if not args.session:
        args.session = find_current_session(projects_dir)
        if args.session:
            print(f"No --session given; auto-detected current session "
                  f"{args.session} (newest transcript).")
    if not args.session:
        print("No session id provided and no transcript found. Skipping token tally.")
        return

    transcript = find_transcript(args.session, projects_dir)
    if transcript is None:
        print(f"Could not find a transcript for session {args.session} under {args.projects_dir}.")
        return

    totals = tally_session(transcript)
    now = dt.datetime.now().isoformat(timespec="seconds")

    # Deduped JSON ledger
    ledger = {}
    if json_path.exists():
        # utf-8-sig, not utf-8: a BOM (left by PowerShell Out-File / Set-Content, or by a
        # hand-edit) makes json.loads fail on byte 0, which used to silently reset the ledger
        # to {} and wipe the cumulative history from the summary.
        try:
            ledger = json.loads(json_path.read_text(encoding="utf-8-sig"))
        except json.JSONDecodeError as exc:
            print(f"WARNING: {json_path} is not valid JSON ({exc}). The cumulative total below "
                  f"covers THIS SESSION ONLY — do not commit it as the project cumulative. "
                  f"Rebuild the ledger from token-usage.csv (append-only) before continuing.")
            ledger = {}
    ledger[args.session] = {"updated": now, **totals}
    json_path.write_text(json.dumps(ledger, indent=2), encoding="utf-8")

    # Append-only CSV
    new_csv = not csv_path.exists()
    with csv_path.open("a", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        if new_csv:
            w.writerow(["timestamp", "session_id", "model", "input", "output",
                        "cache_create", "cache_read", "session_total"])
        w.writerow([now, args.session, totals["model"], totals["input"], totals["output"],
                    totals["cache_create"], totals["cache_read"], totals["total"]])

    # Cumulative summary
    grand = {f: sum(v.get(f, 0) for v in ledger.values())
             for f in ("input", "output", "cache_create", "cache_read", "total")}

    def fmt(n) -> str:
        return f"{int(n):,}"

    cost_line = ""
    if RATES:
        cost = (grand["input"] * RATES["input"] + grand["output"] * RATES["output"]
                + grand["cache_read"] * RATES["cache_read"]
                + grand["cache_create"] * RATES["cache_create"])
        cost_line = f"\n- Estimated cumulative cost: ${cost:,.2f} (approximate)"

    summary = f"""# Token usage — cumulative

Last updated: {now}
Sessions recorded: {len(ledger)}

| Metric | Tokens |
| :-- | --: |
| Input | {fmt(grand['input'])} |
| Output | {fmt(grand['output'])} |
| Cache create | {fmt(grand['cache_create'])} |
| Cache read | {fmt(grand['cache_read'])} |
| **Total** | **{fmt(grand['total'])}** |

Per-session detail is in `Claude_project_documentation/logs/token-usage.csv`.{cost_line}
"""
    summary_path.write_text(summary, encoding="utf-8")

    print(f"Session {args.session} ({totals['model']}): "
          f"in {fmt(totals['input'])}, out {fmt(totals['output'])}, "
          f"cache_read {fmt(totals['cache_read'])}, total {fmt(totals['total'])}.")
    print(f"Project cumulative across {len(ledger)} session(s): {fmt(grand['total'])} tokens.")


if __name__ == "__main__":
    main()
