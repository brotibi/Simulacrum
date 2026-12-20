#!/usr/bin/env bash
# Antigravity SessionStart hook: injects lightweight pointers to .agents/HANDOFF.md
# and the latest synced conversations in .agents/sessions/ so new sessions can
# seamlessly pick up where previous ones left off.

AGENTS_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." 2>/dev/null && pwd)"
PAYLOAD="$(cat 2>/dev/null || true)"

if [[ -n "$AGENTS_DIR" ]] && command -v python3 >/dev/null 2>&1; then
  OUT="$(AGENTS_DIR="$AGENTS_DIR" PAYLOAD="$PAYLOAD" python3 - <<'PY' 2>/dev/null || true
import json
import os
from pathlib import Path

agents_dir = Path(os.environ["AGENTS_DIR"])
raw_payload = os.environ.get("PAYLOAD", "").strip()
current_id = ""
if raw_payload:
    try:
        current_id = str(json.loads(raw_payload).get("conversationId") or "")
    except Exception:
        pass

bullets = []

handoff_path = agents_dir / "HANDOFF.md"
if handoff_path.is_file():
    text = handoff_path.read_text(encoding="utf-8", errors="replace")
    if "<!-- template:uninitialized -->" not in text and text.strip():
        bullets.append("- Curated handoff checkpoint: `.agents/HANDOFF.md`")

sessions_root = agents_dir / "sessions"
recent_sessions = []
if sessions_root.is_dir():
    for mf in sessions_root.glob("*/meta.json"):
        try:
            meta = json.loads(mf.read_text(encoding="utf-8"))
        except Exception:
            continue
        if meta.get("conversationId") and meta.get("conversationId") != current_id:
            recent_sessions.append(meta)

recent_sessions.sort(
    key=lambda m: (m.get("updatedAt") or "", m.get("conversationId") or ""),
    reverse=True,
)

for meta in recent_sessions[:2]:
    cid = meta["conversationId"]
    upd = meta.get("updatedAt") or "unknown time"
    topic = meta.get("topic") or "Untitled"
    bullets.append(
        f"- Synced session (`{upd}`): `.agents/sessions/{cid}/conversation.md` — \"{topic}\""
    )

if not bullets:
    print("{}")
else:
    msg = (
        "Session VCS continuity context is available in this repository:\n"
        + "\n".join(bullets)
        + "\nIf the user asks to resume, continue, or pick up where they left off, "
        "read `.agents/HANDOFF.md` and/or the latest `.agents/sessions/<id>/conversation.md`."
    )
    print(
        json.dumps(
            {
                "injectSteps": [
                    {
                        "systemMessage": {
                            "systemMessage": msg,
                        }
                    }
                ]
            }
        )
    )
PY
)"
  if [[ -n "$OUT" ]]; then
    printf '%s\n' "$OUT"
    exit 0
  fi
fi

printf '{}\n'
