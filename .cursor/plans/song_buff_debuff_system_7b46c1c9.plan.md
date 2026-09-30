---
name: Song Buff Debuff System
overview: Add a genre-based buff/debuff system to BeatMapData so each song applies stat modifiers to both the player and enemies for its duration. Also document the MP3 import workflow clearly.
todos:
  - id: song-buff-data
    content: Create SongBuffData resource script with target, stat, multiplier, flat_bonus
    status: completed
  - id: genre-system
    content: Add genre enum and song_buffs to BeatMapData, with preset buff definitions per genre
    status: completed
  - id: song-buff-manager
    content: Create SongBuffManager that applies/removes buffs on song start/end for both player and enemies
    status: completed
  - id: integration
    content: Wire SongBuffManager into game.gd, game.tscn, and MusicSpawner for enemy multipliers
    status: completed
  - id: songs-dir
    content: Create music/songs/ directory for MP3 imports
    status: completed
isProject: false
---

# Song Buff/Debuff System

## How It Works

Each song (BeatMapData) gets a **genre tag**. The genre determines a set of **player buffs + enemy buffs** that apply for the entire song duration. When the song ends, all song buffs are removed.

```mermaid
flowchart LR
    Song["BeatMapData with Genre Tag"] --> SongBuff["SongBuffManager"]
    SongBuff --> PlayerBuff["Player: +30% Speed"]
    SongBuff --> PlayerDebuff["Player: -15% Damage"]
    SongBuff --> EnemyBuff["Enemies: +20% HP"]
    SongBuff --> EnemyDebuff["Enemies: -10% Speed"]
    Song --> MusicSpawner
    MusicSpawner --> Enemies["Spawn Enemies"]
```



## Genre Definitions

Each genre is a trade-off -- the player gets something good but enemies get stronger too:

- **Allegro** (fast/upbeat): Player +30% speed, +15% attack speed. Enemies +25% speed, +10% damage.
- **Forte** (loud/aggressive): Player +40% damage. Enemies +30% HP, +20% damage.
- **Adagio** (slow/calm): Player +3 HP regen, +20% max health. Enemies +40% HP, -20% speed.
- **Staccato** (sharp/rhythmic): Player +25% attack speed, +20% projectile speed. Enemies +15% speed, spawn rate x1.5.
- **Dolce** (sweet/gentle): Player +30% max health, +2 HP regen. Enemies -10% damage, +20% HP.

## Architecture

### 1. SongBuffData Resource (new: `music/song_buff_data.gd`)

A simple Resource that holds one buff/debuff entry:

```gdscript
class_name SongBuffData
extends Resource

enum TargetType { PLAYER, ENEMY }
enum BuffStat { DAMAGE, SPEED, MAX_HEALTH, ATTACK_SPEED, HEALTH_REGEN, PROJECTILE_SPEED }

@export var target: TargetType = TargetType.PLAYER
@export var stat: BuffStat = BuffStat.DAMAGE
@export var multiplier: float = 1.0  # 1.3 = +30%, 0.8 = -20%
@export var flat_bonus: float = 0.0  # HP regen gibi düz değerler
```

### 2. Add Genre to BeatMapData (modify: `music/beat_map_data.gd`)

Add genre enum and buff array to the existing resource:

```gdscript
enum SongGenre { ALLEGRO, FORTE, ADAGIO, STACCATO, DOLCE, CUSTOM }

@export var genre: SongGenre = SongGenre.ALLEGRO
@export var song_buffs: Array[SongBuffData] = []  # CUSTOM genre için
```

### 3. SongBuffManager (new: `music/song_buff_manager.gd`)

Central manager that applies/removes song buffs:

- On `song_started`: reads genre from BeatMapData, applies preset buffs (or custom if genre=CUSTOM)
- On `song_finished`: removes all song buffs, restores original stats
- Stores original stat values to restore cleanly
- Exposes `get_player_multiplier(stat)` and `get_enemy_multiplier(stat)` for other systems to query

### 4. Integration Points

- **Player stats**: `SongBuffManager` modifies `PassiveManager` multipliers or applies directly to components
- **Enemy stats**: `MusicSpawner._spawn_at_position()` already uses `difficulty_multiplier` -- song enemy buffs multiply on top of this
- **HUD**: Show active song buffs as icons (future enhancement, not in this pass)

### 5. MP3 Import Workflow

Standard Godot editor workflow -- no runtime loading needed:

1. Drag `.mp3` file into `res://music/songs/` folder in Godot
2. Godot auto-imports it as `AudioStreamMP3`
3. Create a new `BeatMapData` resource (`.tres`) in Inspector
4. Assign the audio stream, set BPM, set genre tag
5. Use `BeatMapGenerator` to auto-generate notes, then tweak manually
6. Assign the beat map to `Game > initial_beat_map`

## File Changes


| Action | File                         | Purpose                                               |
| ------ | ---------------------------- | ----------------------------------------------------- |
| NEW    | `music/song_buff_data.gd`    | Single buff/debuff entry resource                     |
| NEW    | `music/song_buff_manager.gd` | Applies/removes song buffs on player and enemies      |
| MODIFY | `music/beat_map_data.gd`     | Add genre enum and song_buffs array                   |
| MODIFY | `music/music_spawner.gd`     | Apply enemy multipliers from SongBuffManager          |
| MODIFY | `scenes/game.gd`             | Add SongBuffManager node, wire signals                |
| MODIFY | `scenes/game.tscn`           | Add SongBuffManager node to scene                     |
| NEW    | `music/songs/`               | Directory for MP3 files (empty, user adds songs here) |


