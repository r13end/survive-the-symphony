---
name: Music HUD Restyle
overview: Restyle the in-game HUD with a music/rhythm aesthetic and add a 5-lane staff visualization showing notes approaching. Only affects the main game screen, not pause/game over menus.
todos:
  - id: staff-visual
    content: Create staff_visual.gd — draws 5 lane lines on game world with spawn flash effects
    status: completed
  - id: hud-restyle
    content: Restyle hud.tscn with music-themed StyleBoxFlat bars, gradients, layout + add song info display
    status: completed
  - id: hud-script
    content: Update hud.gd to show song title, progress, and connect to MusicSpawner
    status: completed
  - id: game-wire
    content: Add StaffVisual to game.tscn and wire it in game.gd
    status: completed
isProject: false
---

# Music-Themed In-Game HUD

## What We're Building

A polished, music-themed HUD with two main parts:

1. **Restyled HUD** — Health bar, XP bar, level, and score with a modern music aesthetic (gradients, glow, icons)
2. **Staff Visualization** — 5 horizontal lane lines visible on the game screen showing where enemies will spawn, like a music sheet

## Staff Visualization

A semi-transparent 5-line staff drawn on the game world (not UI layer) that follows the camera. This gives the player visual feedback about the lane system.

- 5 thin horizontal lines spaced 100px apart (matching `lane_spacing` in MusicSpawner)
- Lines are semi-transparent white/gold with slight glow
- Optional: note markers that briefly flash when an enemy spawns on a lane
- Drawn via a custom `_draw()` override on a Node2D that follows the camera

**New file:** `scenes/staff_visual.gd` — draws the 5 staff lines + spawn flash effects

## Restyled HUD

Replace the plain ProgressBars and Labels with styled versions:

- **Health bar**: Red gradient, rounded, with a heart icon and numeric display
- **XP bar**: Blue/purple gradient, thinner, with level badge
- **Score**: Stylized with a music note icon
- **Song title**: Shows current song name (from BeatMapData)
- **Song progress**: Small bar under the song title

All done via theme overrides and StyleBoxFlat resources in the `.tscn` — no external assets needed.

**Modified files:**

- `scenes/hud.gd` — Add song info display, connect to MusicSpawner signals
- `scenes/hud.tscn` — Complete restyle with StyleBoxFlat theming, new layout

## File Changes


| Action | File                     | Purpose                                  |
| ------ | ------------------------ | ---------------------------------------- |
| NEW    | `scenes/staff_visual.gd` | Draws 5 staff lines on game world        |
| MODIFY | `scenes/hud.gd`          | Add song info, restyle logic             |
| MODIFY | `scenes/hud.tscn`        | Full visual restyle with theme overrides |
| MODIFY | `scenes/game.tscn`       | Add StaffVisual node                     |
| MODIFY | `scenes/game.gd`         | Wire StaffVisual to MusicSpawner         |


