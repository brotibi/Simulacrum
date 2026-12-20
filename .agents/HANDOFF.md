# Session Handoff — Simulacrum

- **Last Updated:** `2026-12-20T14:53:00-08:00`
- **Previous Session:** [`efa4d0f8-d1a6-464f-a129-413d2c5e049c`](./sessions/efa4d0f8-d1a6-464f-a129-413d2c5e049c/conversation.md) (`2026-11-28T21:00:43Z`)

## Current Goal & Status
- **Simulacrum** (Godot 4.7 PS1 Silent Hill-style 3D horror game & **Simulacrum Studio** in-engine suite on the `dev` worktree) has four integrated studio editors completed and pushed to `origin/dev`:
  1. **Object Editor (`1. Object Editor`)**: Procedural PS1 multi-part object creation with per-part transforms, textures, shaders, and dual JSON + `.tscn` export (`content/objects/`, `scenes/objects/`).
  2. **Room Editor (`2. Room Editor`)**: Room geometry, customizable floor/ceiling toggles, thickness, Y-offsets, PS1 subdivisions, independent floor/ceiling/wall materials, skybox modes (`procedural_sky`, `solid_color`, `custom_panorama`), fog controls, and interactive 3D gizmo placement for objects and NPCs.
  3. **Shader Editor (`3. Shader Editor`)**: Built-in `.gdshader` `CodeEdit` IDE with syntax highlighting, starter spatial/post-FX templates, live 3D environment compilation (`Sphere + Box + Floor Showcase`, `Current Edited Object`, `Current Edited Room`, `Current Edited NPC`), and direct saving to `res://shaders/*.gdshader`.
  4. **NPC Creator (`4. NPC Creator`)**: `humanoid`, `custom_parts`, and `custom_model` rigs, procedural PS1 animations (`idle_breathe`, `eerie_twitch`, `walk_cycle`, `limp_shamble`), runtime AI (`idle`, `wander`, `chase_player`, `friendly_static`), and player `[E]` HUD dialogue (`scripts/npc_actor.gd`, `scripts/player.gd`).

## Working Tree State (`dev` branch)
- Local uncommitted modifications exist in:
  - `content/rooms/silent_corridor.json`
  - `scenes/rooms/silent_corridor.tscn`
  - `scenes/main.tscn`
  - `scripts/npc_actor.gd.uid`

## Key Files
- `tools/simulacrum_studio.gd` — Unified 4-mode Simulacrum Studio UI & 3D viewport gizmos
- `scripts/simulacrum_builder.gd` — Procedural mesh/material/scene/NPC/shader builder & serializer
- `scripts/npc_actor.gd` & `scripts/player.gd` — Runtime NPC AI, procedural limb/twitch animation, and dialogue HUD

## Next Steps
1. Review and commit current `silent_corridor` / `main.tscn` edits along with `.agents/` and `AGENTS.md` on `dev`.
2. Continue building new rooms, NPC behaviors, inventory/items, or horror gameplay triggers in Simulacrum Studio.
