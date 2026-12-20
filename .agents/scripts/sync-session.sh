#!/usr/bin/env bash
# Antigravity Stop hook: mirrors active session transcript, readable Markdown
# digest, and Markdown artifacts into .agents/sessions/<conversationId>/.
# Always outputs valid Stop-hook JSON so agent execution is never disrupted.

AGENTS_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." 2>/dev/null && pwd)"
PAYLOAD="$(cat 2>/dev/null || true)"

if [[ -n "$AGENTS_DIR" ]] && command -v python3 >/dev/null 2>&1; then
  AGENTS_DIR="$AGENTS_DIR" PAYLOAD="$PAYLOAD" python3 - <<'PY' >/dev/null 2>&1 || true
import glob
import json
import os
from pathlib import Path
import re
import sys

agents_dir = Path(os.environ["AGENTS_DIR"])
raw_payload = os.environ.get("PAYLOAD", "").strip()
if not raw_payload:
    sys.exit(0)

try:
    data = json.loads(raw_payload)
except Exception:
    sys.exit(0)

conv_id = str(data.get("conversationId") or "").strip()
if not conv_id or not re.fullmatch(r"[A-Za-z0-9._-]+", conv_id):
    sys.exit(0)

model_name = str(data.get("modelName") or "unknown")
home = Path.home()

# Locate transcript.jsonl across Antigravity 2.0, IDE, and CLI layouts
candidate_transcripts = []
if data.get("transcriptPath"):
    candidate_transcripts.append(Path(data["transcriptPath"]).expanduser())
if data.get("artifactDirectoryPath"):
    candidate_transcripts.append(
        Path(data["artifactDirectoryPath"]).expanduser()
        / ".system_generated"
        / "logs"
        / "transcript.jsonl"
    )
for surface in ("antigravity", "antigravity-ide", "antigravity-cli"):
    candidate_transcripts.append(
        home
        / ".gemini"
        / surface
        / "brain"
        / conv_id
        / ".system_generated"
        / "logs"
        / "transcript.jsonl"
    )

transcript_path = next((p for p in candidate_transcripts if p.is_file()), None)

# Locate artifact directory
candidate_artifacts = []
if data.get("artifactDirectoryPath"):
    candidate_artifacts.append(Path(data["artifactDirectoryPath"]).expanduser())
for surface in ("antigravity", "antigravity-ide", "antigravity-cli"):
    candidate_artifacts.append(home / ".gemini" / surface / "brain" / conv_id)

artifact_dir = next((p for p in candidate_artifacts if p.is_dir()), None)

if transcript_path is None and artifact_dir is None:
    sys.exit(0)

SECRET_PATTERNS = [
    (re.compile(r"\bgh[pousr]_[A-Za-z0-9_]{20,}\b"), "[REDACTED_GITHUB_TOKEN]"),
    (re.compile(r"\bgithub_pat_[A-Za-z0-9_]{20,}\b"), "[REDACTED_GITHUB_PAT]"),
    (re.compile(r"\bsk-[A-Za-z0-9_-]{20,}\b"), "[REDACTED_API_KEY]"),
    (re.compile(r"\bAIza[0-9A-Za-z_-]{35}\b"), "[REDACTED_GOOGLE_API_KEY]"),
    (re.compile(r"\bxox[baprs]-[A-Za-z0-9-]{15,}\b"), "[REDACTED_SLACK_TOKEN]"),
    (
        re.compile(r"(ANTIGRAVITY_CSRF_TOKEN=)[A-Za-z0-9._-]+"),
        r"\1[REDACTED]",
    ),
]


def redact(text: str) -> str:
    for pattern, repl in SECRET_PATTERNS:
        text = pattern.sub(repl, text)
    return text


def clean_user_content(raw: str) -> str:
    match = re.search(r"<USER_REQUEST>\s*(.*?)\s*</USER_REQUEST>", raw, re.DOTALL)
    if match:
        return match.group(1).strip()
    # Strip known system metadata tags if present without <USER_REQUEST>
    cleaned = re.sub(
        r"<(ADDITIONAL_METADATA|USER_SETTINGS_CHANGE)>.*?</\1>",
        "",
        raw,
        flags=re.DOTALL,
    )
    return cleaned.strip()


session_dir = agents_dir / "sessions" / conv_id
session_dir.mkdir(parents=True, exist_ok=True)

# Copy top-level markdown artifacts if any exist
artifact_names = []
if artifact_dir is not None:
    md_files = sorted(p for p in artifact_dir.glob("*.md") if p.is_file())
    if md_files:
        art_dest = session_dir / "artifacts"
        art_dest.mkdir(parents=True, exist_ok=True)
        for md in md_files:
            artifact_names.append(md.name)
            (art_dest / md.name).write_text(
                redact(md.read_text(encoding="utf-8", errors="replace")),
                encoding="utf-8",
            )

started_at = ""
updated_at = ""
first_prompt = ""
last_prompt = ""
user_turns = 0
md_sections = []
pending_tools: list[str] = []

def summarize_tools(tools: list[str]) -> str:
    counts: dict[str, int] = {}
    for t in tools:
        counts[t] = counts.get(t, 0) + 1
    return ", ".join(f"{k} (x{v})" if v > 1 else k for k, v in counts.items())


if transcript_path is not None:
    raw_compact = transcript_path.read_text(encoding="utf-8", errors="replace")
    (session_dir / "transcript.jsonl").write_text(redact(raw_compact), encoding="utf-8")

    # Prefer transcript_full.jsonl for generating conversation.md so assistant
    # responses and user prompts are never cut off by compact-log truncation.
    full_candidate = transcript_path.with_name("transcript_full.jsonl")
    source_for_md = (
        full_candidate.read_text(encoding="utf-8", errors="replace")
        if full_candidate.is_file()
        else raw_compact
    )

    for line in source_for_md.splitlines():
        line = line.strip()
        if not line:
            continue
        try:
            step = json.loads(line)
        except Exception:
            continue

        ts = str(step.get("created_at") or "")
        if ts:
            if not started_at:
                started_at = ts
            updated_at = ts

        stype = step.get("type")
        if stype == "USER_INPUT":
            if pending_tools:
                md_sections.append(f"> _Tools used: {summarize_tools(pending_tools)}_\n")
                pending_tools = []
            msg = redact(clean_user_content(str(step.get("content") or "")))
            if not msg:
                continue
            user_turns += 1
            first_line = " ".join(msg.splitlines()[0].split())[:100]
            if not first_prompt:
                first_prompt = first_line
            last_prompt = first_line
            header_ts = f" ({ts})" if ts else ""
            md_sections.append(f"---\n\n## User{header_ts}\n\n{msg}\n")

        elif stype == "PLANNER_RESPONSE":
            for tc in step.get("tool_calls") or []:
                tname = tc.get("name")
                if tname:
                    pending_tools.append(f"`{tname}`")
            content = redact(str(step.get("content") or "").strip())
            if content:
                if pending_tools:
                    md_sections.append(f"> _Tools used: {summarize_tools(pending_tools)}_\n")
                    pending_tools = []
                header_ts = f" ({ts})" if ts else ""
                md_sections.append(f"## Assistant{header_ts}\n\n{content}\n")

    if pending_tools:
        md_sections.append(f"> _Tools used (in progress): {summarize_tools(pending_tools)}_\n")

artifacts_line = (
    ", ".join(f"[`{n}`](./artifacts/{n})" for n in artifact_names)
    if artifact_names
    else "None"
)
header = [
    f"# Conversation `{conv_id}`\n",
    f"- **Topic:** {first_prompt or 'Untitled session'}",
    f"- **Started:** `{started_at or 'unknown'}`",
    f"- **Last Updated:** `{updated_at or 'unknown'}`",
    f"- **User Turns:** {user_turns}",
    f"- **Model:** `{model_name}`",
    f"- **Artifacts:** {artifacts_line}\n",
]
(session_dir / "conversation.md").write_text(
    "\n".join(header) + "\n" + "\n".join(md_sections),
    encoding="utf-8",
)

meta = {
    "conversationId": conv_id,
    "startedAt": started_at,
    "updatedAt": updated_at,
    "topic": first_prompt or "Untitled session",
    "lastPrompt": last_prompt or "",
    "userTurns": user_turns,
    "artifacts": artifact_names,
}
(session_dir / "meta.json").write_text(
    json.dumps(meta, indent=2) + "\n", encoding="utf-8"
)

# Rebuild .agents/sessions/INDEX.md sorted newest-first
sessions_root = agents_dir / "sessions"
all_meta = []
for mf in sessions_root.glob("*/meta.json"):
    try:
        all_meta.append(json.loads(mf.read_text(encoding="utf-8")))
    except Exception:
        continue

all_meta.sort(key=lambda m: (m.get("updatedAt") or "", m.get("conversationId") or ""), reverse=True)

index_lines = [
    "# Synced Conversations\n",
    "Automatically updated at the end of every Antigravity turn via `.agents/hooks.json`.\n",
    "| Last Updated (UTC) | Topic | Turns | Session Log |",
    "| :--- | :--- | :---: | :--- |",
]
for m in all_meta:
    cid = m.get("conversationId", "")
    upd = m.get("updatedAt") or "unknown"
    topic = (m.get("topic") or "Untitled").replace("|", "\\|")
    turns = m.get("userTurns", 0)
    short_id = cid[:8] if cid else "session"
    index_lines.append(
        f"| `{upd}` | {topic} | {turns} | [`{short_id}...`](./{cid}/conversation.md) |"
    )

(sessions_root / "INDEX.md").write_text("\n".join(index_lines) + "\n", encoding="utf-8")
PY
fi

printf '{"decision": "stop"}\n'
