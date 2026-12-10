# Game Design Document — Survive the Symphony : Soulgiver

**Version:** 0.1  
**Engine:** Godot 4.6, C#  
**Genre:** 2D survivor-like, music-driven enemy spawn

---

## 1. Game scene (full detail) — first in list

The game scene is the core playable screen. All other screens support or lead into it.

### 1.1 Scene root and hierarchy

- **Root:** `Node2D` (name: `Game`).
- **Children (order and role):**
  - **Camera2D** — follows player; no smoothing required in spec (can be direct position copy in _Process).
  - **Player** — instance of `player.tscn`; CharacterBody2D, group `"player"`.
  - **EnemyPool** — Node; script manages pool of Enemy instances; references `enemy.tscn` and enemy types.
  - **EnemySpawner** — Node; timer-based fallback spawn; references EnemyPool and enemy type list (normal/fast/tanky).
  - **MusicSpawner** — Node; plays song from BeatMapData, spawns enemies on note events; references EnemyPool and pitch→EnemyData list (Soprano/Mezzo/Alto/Tenor/Bass).
  - **StaffVisual** — Node2D; draws 5 lane lines in world; listens to MusicSpawner.NoteSpawned, flashes lane with pitch color.
  - **SongBuffManager** — Node; applies/removes genre buffs when song starts/ends; references Player and PassiveManager.
  - **GemDropper** — Node; on enemy death, may spawn XP gem at position; references gem scene.
  - **UpgradeManager** — Node; holds ability and passive pools; shows upgrade UI on level-up; references AbilityManager, PassiveManager, UpgradeUI.
  - **HUD** — CanvasLayer instance (hud.tscn); health, XP, level, score, song title, song progress bar.
  - **PauseMenu** — CanvasLayer instance; Resume, Restart, Quit; process_mode ALWAYS.
  - **GameOver** — CanvasLayer instance; shows on player death; Restart, Quit (and optionally "Change song").
  - **UpgradeUI** — CanvasLayer instance; level-up choices panel; process_mode ALWAYS.

### 1.2 Game scene data flow

- **On ready:**
  - Set EnemySpawner.enemy_pool = EnemyPool, MusicSpawner.enemy_pool = EnemyPool.
  - Connect Player.HealthComponent.Died → Game.OnPlayerDied.
  - Connect EnemyPool.EnemyKilled → Game.OnEnemyKilled (score, gem drop).
  - Connect HUD.ScoreChanged → Game.OnScoreChanged (difficulty scaling).
  - Connect Player.LevelSystem.LeveledUp → Game.OnPlayerLeveledUp (show upgrade choices).
  - Connect UpgradeManager + UpgradeUI (UpgradeUI.ChoiceMade → apply choice; if first weapon pick, start spawning).
  - Connect MusicSpawner.SongStarted → SongBuffManager.ApplyBuffs, HUD (song title/progress show).
  - Connect MusicSpawner.SongFinished → SongBuffManager.RemoveBuffs; optionally show SongPopup.
  - Connect MusicSpawner.NoteSpawned → StaffVisual.FlashLane(lane, pitch_class).
  - Connect HUD to MusicSpawner (song progress update in _Process).
  - Create SongLibrary, load; read GameState.SelectedSongId and GameState.MonsterDensity.
  - If first run: do **not** start MusicSpawner yet; show **initial weapon pick** (UpgradeManager.ShowUpgradeChoices(1)). If not first run and SelectedSongId set: start MusicSpawner from library; else start EnemySpawner as fallback.

- **Spawning start (after first weapon pick or when entering with song selected):**
  - If music mode and SelectedSongId non-empty: MusicSpawner.PlayFromLibrary(songLibrary, songId); MusicSpawner and EnemySpawner both enabled (EnemySpawner at lower rate as backup).
  - Else: EnemySpawner only.

- **On player death:**
  - MusicSpawner.StopSong(); SongBuffManager.RemoveBuffs(); hide SongPopup if visible.
  - If first death (flag in GameState): show Song Select UI (change scene or overlay) so player picks song + density for next run.
  - Else: show GameOver panel with final score; Restart / Quit (and optionally "Change song").

### 1.3 Game scene — HUD (every detail)

- **CanvasLayer** (layer default).
- **Top-left panel (PanelContainer):**
  - **Health row:** Heart icon (Label "♥"), ProgressBar (health), Label (current/max or current only). Colors: HP fill (0.9, 0.15, 0.2), bg (0.15, 0.05, 0.05, 0.85).
  - **XP row:** Level badge Label ("Lv.1" or "MAX"), ProgressBar (XP to next level). Colors: XP fill (0.4, 0.3, 0.95), bg (0.08, 0.05, 0.18, 0.85).
  - **Score row:** Note icon "♪", Score Label. Font color (1, 0.95, 0.8).
- **Top-center (above player):**
  - Song title Label (empty until song starts); font (1, 0.85, 0.3, 0.9).
  - Song progress ProgressBar (0–1); bg (0.05, 0.05, 0.12), fill (1, 0.85, 0.2, 0.9). Hidden when no song.
- **Connections:** Player HealthComponent.HealthChanged → update health bar/label; LevelSystem.XpChanged → update XP bar; LevelSystem.LeveledUp → update level badge; LevelSystem.MaxLevelReached → show "MAX". MusicSpawner SongStarted → show title and progress bar; SongFinished → clear/hide. Score updated by Game on each kill; HUD.AddScore(amount) and emit ScoreChanged.

### 1.4 Game scene — StaffVisual (lane lines and spawn light)

- **Node2D**, z_index = -10 (behind gameplay).
- **Lane settings:** lane_spacing = 160 (must match MusicSpawner); line_width_px large (e.g. 10000) so lines span the view.
- **Draw:** 5 horizontal lines in world space; Y positions = (lane - 2) * lane_spacing (lane 0–4). Line color default (1, 0.85, 0.3, 0.15); thickness 1.5.
- **Flash:** On NoteSpawned(lane, pitch_class), set a per-lane flash timer (e.g. 0.3 s). In _Process decrease timers; in _Draw for each lane with active flash draw a highlight (same pitch color: Soprano yellow, Mezzo cyan, Alto green, Tenor orange, Bass purple). Flash color alpha ~0.5–0.7 so it’s visible but not overwhelming.

### 1.5 Game scene — input

- **Movement:** move_up, move_down, move_left, move_right (WASD). Handled by Player (VelocityComponent + state machine).
- **Pause:** pause action (Escape). Handled by PauseMenu (unhandled input); toggles tree paused and panel visibility. When paused, only PauseMenu and nodes with process_mode ALWAYS run.

### 1.6 Game scene — physics layers (used in this scene)

- Player: layer 1, mask 2 (Enemy).
- Enemy: layer 2, mask 1 (Player).
- PlayerHurtbox: layer 4 (EnemyHurtbox), mask 8 (Enemy hits).
- EnemyHurtbox: layer 8, mask 16 (Projectile hits).
- Projectile: layer 16, mask 8.

### 1.7 Game scene — signals (summary)

| Source | Signal | Subscribers |
|--------|--------|-------------|
| Player.HealthComponent | Died, HealthChanged | Game, HUD |
| Player.LevelSystem | XpChanged, LeveledUp, MaxLevelReached | Game, HUD |
| EnemyPool | EnemyKilled(position) | Game |
| MusicSpawner | SongStarted, SongFinished, NoteSpawned(lane, pitch) | Game, HUD, StaffVisual, SongBuffManager |
| UpgradeUI | ChoiceMade(choice) | Game (→ UpgradeManager.ApplyChoice) |
| HUD | ScoreChanged(score) | Game (difficulty) |

---

## 2. Other screens (flow and purpose)

- **Cutscene 1:** App start; one of N versions (random/rotation); no music UI; on end → Main Menu. Optional skip.
- **Main menu:** Start (→ Cutscene 2), Options (placeholder), Quit. No Song Select here.
- **Cutscene 2:** After Start; then load Game with one fixed music (first run). First death → Song Select.
- **Song Select (Souls):** Shown after first death (and from Game Over "Change song"). Song list (user://songs/ + JSON), Import/Preview/Delete, **Monster density** (Beginner / Intermediate / Virtuöz). On Play → set GameState.SelectedSongId + MonsterDensity, go to Game.
- **Pause:** ESC; Resume, Restart (reload Game), Quit (Main Menu). Tree paused.
- **Game Over:** Final score; Restart, Quit, optionally "Change song" → Song Select.
- **Level-up (Upgrade UI):** When LevelSystem levels up; 3 choices (weapon or passive); pause tree until choice; first time level 1 = weapon pick only.

---

## 3. Music and spawn (concise)

- **SongLibrary:** user://songs/, user://song_library.json; Import MP3/OGG, BPM detect, GetBeatMap(songId), GetAudioStream(songId).
- **BeatMapData:** song_name, AudioStream, bpm, genre, notes[] (NoteEvent: time, lane 0–4, pitch_class 0–4), base_difficulty.
- **RuntimeBeatMapGenerator:** From stream + name → BPM, genre, generate notes by section density.
- **MusicSpawner:** PlayFromLibrary(library, songId); _Process advances time, for each note at current time apply **MonsterDensity** (Beginner e.g. 30% notes, Intermediate ~60%, Virtuöz 100%); spawn via EnemyPool at lane Y, pitch→EnemyData; emit NoteSpawned.
- **SongBuffManager:** On SongStarted apply genre buffs to player and future spawned enemies; on SongFinished remove.

---

## 4. Player, enemies, combat

- **Player:** CharacterBody2D, VelocityComponent, HealthComponent, HurtboxComponent, LevelSystem, AbilityManager, PassiveManager, StateMachine (Idle/Move/Dead). Movement from input; abilities from AbilityManager (weapons); passives from PassiveManager (stats).
- **Enemy:** CharacterBody2D, VelocityComponent, HealthComponent, HitboxComponent, StateMachine (Chase/Dead). ApplyData(EnemyData, difficulty_multiplier). On death emit position for gem drop and score.
- **EnemyPool:** Pool of Enemy instances; Spawn(pos, data, difficulty) returns enemy.
- **Abilities:** AbilityData (name, attack_strategy, projectile_scene, damage, cooldown, …). UpgradeManager offers choices at level 1, 4, 7 (new weapons) and mixed (weapon upgrade + passives) otherwise.

---

## 5. Assets, input, design (reference)

- **Input:** move_up (W), move_down (S), move_left (A), move_right (D), pause (Escape). Deadzone 0.5.
- **Layers:** 1 Player, 2 Enemy, 3 PlayerHurtbox, 4 EnemyHurtbox, 5 Projectile.
- **Display:** Viewport 1920×1080, window 1280×720, stretch canvas_items/expand, clear (0.04, 0.03, 0.08, 1).
- **Art:** 1 player texture; 15 enemy textures (5 pitch × Mono/Duo/Tail) + 3 shared for classic spawn; 8 weapon icons; projectile/gem reuse. Audio: user://songs/; optional res://music/songs/ for first run.
- **Pitch colors:** Soprano yellow, Mezzo cyan, Alto green, Tenor orange, Bass purple (staff/flash).

---

## 6. Tests

### 6.1 Game scene — core

- **T1.** Enter Game scene (with SelectedSongId and density set): MusicSpawner starts, BGM plays, HUD shows song title and progress bar.
- **T2.** Enter Game scene (first run, no song): Initial weapon pick appears; after choosing one weapon, spawning starts (music or fallback).
- **T3.** Player movement: WASD moves character; camera follows player.
- **T4.** Enemy spawn: Enemies appear on lanes (music mode) or from spawner (fallback); StaffVisual flashes correct lane with correct pitch color on each spawn.
- **T5.** Combat: Player weapons hit enemies (EnemyHurtbox); enemies with Hitbox damage player (HealthComponent); health bar and XP bar update.
- **T6.** Enemy death: Score increases; XP gem may drop; gem collection adds XP; level-up triggers Upgrade UI.
- **T7.** Level-up: Upgrade UI shows 3 choices; selecting one applies upgrade and resumes game; at level 1 first time only weapons are offered.
- **T8.** Pause: ESC toggles pause panel; Resume continues; Restart reloads Game; Quit goes to Main Menu.
- **T9.** Player death: Music stops; if first death → Song Select; else Game Over with Restart/Quit.
- **T10.** Monster density: Beginner spawns fewer enemies per note; Virtuöz spawns on every note (visually and by count).

### 6.2 Song Select and flow

- **T11.** Song Select: List shows imported songs; Import opens file dialog; selecting a song shows details; Play sets GameState and loads Game.
- **T12.** Monster density in Song Select: Choosing Beginner/Intermediate/Virtuöz is stored and used in Game for spawn rate.
- **T13.** First death flow: First run (fixed music) → death → Song Select appears (not only Game Over).

### 6.4 Music and data

- **T14.** SongLibrary: Import MP3 creates entry in user://songs/ and song_library.json; GetBeatMap returns BeatMapData; BPM and genre set.
- **T15.** Song end: When song finishes, SongBuffManager removes buffs; SongPopup may show (if implemented) for next song choice.
- **T16.** Song buffs: When song starts, player and spawned enemies receive genre-based stat modifiers until song end.

### 6.5 Regression / smoke

- **T17.** Full loop: Cutscene 1 → Main Menu → Start → Cutscene 2 → Game (first run) → die → Song Select → pick song + density → Play → Game runs with chosen song and density.
- **T18.** Restart from Game Over keeps same song/density (or goes to Song Select if "Change song" chosen).
- **T19.** No null refs: Game runs without errors when SelectedSongId is empty (fallback spawner only).

---

*End of GDD. Use this for implementation and test planning.*
