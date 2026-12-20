# Workspace Agent Rules

<!-- session-vcs:start -->
## Session Continuity & Version-Controlled Conversations

This repository tracks Antigravity conversation history and handoff state in `.agents/`:

- **Curated Handoff Checkpoint (`.agents/HANDOFF.md`)**: Contains the latest active goal, architectural decisions, modified files, and next steps.
- **Auto-Synced Conversations (`.agents/sessions/`)**: Automatically updated at the end of every agent turn via `.agents/hooks.json`. Check `.agents/sessions/INDEX.md` for chronological links to each session's readable `conversation.md`, raw `transcript.jsonl`, and `artifacts/`.
- **Resuming Work**: When the user asks to "pick up where we left off", "continue", or "resume", read `.agents/HANDOFF.md` and the most recent `.agents/sessions/<id>/conversation.md` first before acting.
- **Saving a Checkpoint**: When the user asks to "update handoff", "checkpoint", or prepare to switch machines/commit, follow the `handoff` skill in `.agents/skills/handoff/SKILL.md` to update `.agents/HANDOFF.md` and copy active plan artifacts into `.agents/plans/`.
<!-- session-vcs:end -->
