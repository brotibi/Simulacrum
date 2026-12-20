---
name: handoff
description: >-
  Save a structured session handoff checkpoint to version control (.agents/HANDOFF.md)
  or resume work from a previous conversation's handoff and synced session logs
  (.agents/sessions/). Use when the user asks to update/save a handoff, checkpoint
  progress before committing or switching machines, or pick up where they left off.
---

# Session Handoff & Continuity

Use this skill to checkpoint work into version control before switching machines/sessions, or to seamlessly resume from a previous session.

---

## Mode 1: Save / Update Handoff Checkpoint

Trigger when the user says things like *"update handoff"*, *"save handoff"*, *"checkpoint this session"*, or *"prepare to switch machines"*.

1. **Sync Active Plan / Walkthrough Artifacts (if any)**:
   - Check your current conversation's artifact directory (`<appDataDir>/brain/<conversation-id>/`) for any user-facing `*.md` artifacts (plans, task lists, walkthroughs).
   - Copy relevant active plans into `.agents/plans/` so they are cleanly tracked alongside `.agents/HANDOFF.md`.
2. **Write `.agents/HANDOFF.md`**:
   - Remove the `<!-- template:uninitialized -->` marker if present.
   - Overwrite `.agents/HANDOFF.md` with concise, actionable sections:
     - **Last Updated & Conversation ID**: ISO timestamp + current conversation ID.
     - **Current Goal & Status**: What we are building/fixing and exact completion state.
     - **Key Decisions & Context**: Architectural choices, constraints, gotchas discovered, and rejected alternatives (so the next session doesn't re-investigate solved problems).
     - **Relevant Files & Plans**: Key modified/inspected files and any `.agents/plans/*.md` files.
     - **Next Steps & Open Questions**: Ordered, concrete checklist starting with the very next action to take.
3. **Verify Git Status**:
   - Run `git status --short` (if inside a Git repository) and report the updated `.agents/HANDOFF.md` and `.agents/sessions/` paths ready to commit and push.

---

## Mode 2: Resume / Pick Up Where We Left Off

Trigger when the user says things like *"pick up where I left off"*, *"continue from handoff"*, *"resume last session"*, or *"what were we working on?"*.

1. **Read Curated & Auto-Synced State**:
   - Read `.agents/HANDOFF.md` (if present and initialized).
   - Read `.agents/sessions/INDEX.md` (if present) and read the most recent session's `.agents/sessions/<id>/conversation.md` (especially if it is newer than `.agents/HANDOFF.md`).
   - Only read `.agents/sessions/<id>/transcript.jsonl` or `.agents/sessions/<id>/artifacts/` if you need exact low-level tool output or artifact details not covered in `conversation.md`.
2. **Confirm & Proceed**:
   - Briefly summarize (3-6 bullets) where work left off and the immediate next step.
   - If the user asked you to continue executing, proceed directly with Step 1; if the next step has ambiguity, ask before modifying code.
