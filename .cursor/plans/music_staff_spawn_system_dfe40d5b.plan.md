---
name: Music Staff Spawn System
overview: Replace the current random enemy spawner with a music-driven system where a beat map file controls enemy spawns. 5 horizontal lanes (like a music staff) determine spawn position, 5 pitch ranges determine enemy type, and note timing/proximity determines spawn direction (left/right/both).
todos:
  - id: beat-map-resources
    content: Create BeatMapData and NoteEvent resource scripts in music/
    status: completed
  - id: music-spawner
    content: Create MusicSpawner that reads beat maps, plays audio, and spawns enemies on 5 lanes with direction logic
    status: completed
  - id: enemy-lane-movement
    content: Modify chase_state.gd and enemy.gd to support lane-phase horizontal movement before free chase
    status: completed
  - id: five-enemy-types
    content: Create 5 new EnemyData .tres resources (Soprano, Mezzo, Alto, Tenor, Bass)
    status: completed
  - id: beat-map-generator
    content: Create beat map generator tool using AudioEffectSpectrumAnalyzer for hybrid workflow
    status: completed
  - id: game-integration
    content: Integrate MusicSpawner into game.gd and game.tscn, wire up signals
    status: completed
isProject: false
---

# Music Staff Enemy Spawn System

## Core Concept

Enemies spawn on 5 horizontal lanes (like a music staff) synchronized to a beat map derived from the song playing. The system has 3 layers:

```
SONG FILE (.ogg/.mp3) --> BEAT MAP (.tres) --> MUSIC SPAWNER --> enemies on lanes
```

```mermaid
flowchart TD
    SongFile["Song Audio File"] --> BeatMapTool["Beat Map Generator Tool"]
    BeatMapTool --> BeatMap["BeatMapData Resource (.tres)"]
    BeatMap --> MusicSpawner["MusicSpawner Node"]
    MusicSpawner --> Lane1["Lane 1 - Top - Highest Pitch"]
    MusicSpawner --> Lane2["Lane 2"]
    MusicSpawner --> Lane3["Lane 3 - Middle"]
    MusicSpawner --> Lane4["Lane 4"]
    MusicSpawner --> Lane5["Lane 5 - Bottom - Lowest Pitch"]
    Lane1 --> EnemyType1["Enemy Type 1 - Soprano"]
    Lane2 --> EnemyType2["Enemy Type 2 - Mezzo"]
    Lane3 --> EnemyType3["Enemy Type 3 - Alto"]
    Lane4 --> EnemyType4["Enemy Type 4 - Tenor"]
    Lane5 --> EnemyType5["Enemy Type 5 - Bass"]
```



## Architecture

### 1. BeatMapData Resource (new file: `music/beat_map_data.gd`)

A Resource that stores the note timeline for a song. Each note entry contains:

- `time` (float) -- when the note plays (seconds from song start)
- `lane` (int 0-4) -- which of the 5 lanes (0=top/highest, 4=bottom/lowest)
- `pitch_class` (int 0-4) -- maps to one of 5 enemy types

```gdscript
class_name BeatMapData
extends Resource

@export var song_name: String = ""
@export var audio_stream: AudioStream
@export var bpm: float = 120.0
@export var notes: Array[Dictionary] = []
# Each note: { "time": 1.5, "lane": 2, "pitch_class": 2 }
```

### 2. NoteEvent Resource (new file: `music/note_event.gd`)

Individual note data for type safety:

```gdscript
class_name NoteEvent
extends Resource

@export var time: float = 0.0
@export var lane: int = 0       # 0-4 (top to bottom)
@export var pitch_class: int = 0 # 0-4 (enemy type)
```

### 3. MusicSpawner (new file: `music/music_spawner.gd`)

Replaces `EnemySpawner` as the primary spawn driver during music phases. Core logic:

- Plays the song via `AudioStreamPlayer`
- Reads the beat map and maintains a cursor (current note index)
- Each frame, checks if the next note's `time` has been reached
- On note hit: spawns enemy on the correct lane, from the correct direction
- **Direction logic**: if the next note is within ~0.15s of the current one, spawn from BOTH sides. Otherwise alternate left/right.
- **Lane positions**: 5 evenly spaced Y-positions relative to the player, spread across the screen height

```
Lane 0 (top):    player.y - 200
Lane 1:          player.y - 100
Lane 2 (middle): player.y
Lane 3:          player.y + 100
Lane 4 (bottom): player.y + 200
```

- Enemies spawn off-screen left or right at the lane's Y position
- After spawning, enemies move horizontally along the lane
- When within a threshold distance of the player, they switch to free chase (existing chase_state)

### 4. Five New Enemy Types (extend existing `EnemyData`)

Create 5 `.tres` resources in `enemies/resources/`:


| Pitch Class | Name    | Lane   | Characteristics         |
| ----------- | ------- | ------ | ----------------------- |
| 0           | Soprano | Top    | Fast, fragile, small    |
| 1           | Mezzo   | 2nd    | Balanced, mid-range     |
| 2           | Alto    | Middle | Standard, all-rounder   |
| 3           | Tenor   | 4th    | Slower, tougher         |
| 4           | Bass    | Bottom | Slow tank, high HP, big |


These use the existing `EnemyData` resource -- just new `.tres` files with different stats/colors.

### 5. Enemy Lane Movement (modify: `enemies/states/chase_state.gd`)

Add a "lane phase" to the chase state:

- When `enemy.lane_target_x` is set, move horizontally toward it first
- Once within threshold of player's X (or a set distance), switch to normal chase behavior
- This gives the "notes flowing along the staff" feel before enemies break free

### 6. Beat Map Generator Tool (new file: `music/beat_map_generator.gd`)

An `@tool` script or EditorPlugin that:

- Takes an audio file
- Uses `AudioEffectSpectrumAnalyzer` to detect frequency peaks
- Buckets frequencies into 5 pitch ranges
- Outputs a `BeatMapData` resource with note events
- You can then manually tweak the generated map in the Godot inspector

### 7. Integration with game.gd

- `game.gd` creates a `MusicSpawner` instead of (or alongside) `EnemySpawner`
- The old `EnemySpawner` can remain for non-music phases or as fallback
- `MusicSpawner` uses the same `EnemyPool` for spawning
- Difficulty scaling still applies via `difficulty_multiplier`

## File Changes Summary


| Action | File                                                                   |
| ------ | ---------------------------------------------------------------------- |
| NEW    | `music/beat_map_data.gd` -- song beat map resource                     |
| NEW    | `music/note_event.gd` -- individual note data                          |
| NEW    | `music/music_spawner.gd` -- music-driven spawner                       |
| NEW    | `music/beat_map_generator.gd` -- tool to generate beat maps from audio |
| MODIFY | `enemies/states/chase_state.gd` -- add lane movement phase             |
| MODIFY | `enemies/enemy.gd` -- add lane/direction properties                    |
| MODIFY | `scenes/game.gd` -- integrate MusicSpawner                             |
| MODIFY | `scenes/game.tscn` -- add MusicSpawner + AudioStreamPlayer nodes       |
| NEW    | `enemies/resources/enemy_soprano.tres` -- pitch class 0                |
| NEW    | `enemies/resources/enemy_mezzo.tres` -- pitch class 1                  |
| NEW    | `enemies/resources/enemy_alto.tres` -- pitch class 2                   |
| NEW    | `enemies/resources/enemy_tenor.tres` -- pitch class 3                  |
| NEW    | `enemies/resources/enemy_bass.tres` -- pitch class 4                   |


## Boss Stage Note

Boss stages with additional mechanics are acknowledged but deferred to a follow-up task. The `MusicSpawner` will emit signals (`song_section_changed`, `boss_phase_started`) that can be hooked into later for boss-specific behavior.