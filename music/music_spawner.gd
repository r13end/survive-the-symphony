class_name MusicSpawner
extends Node

## Müzik tabanlı düşman spawn sistemi — beat map'e göre 5 şeritte düşman üretir
## Nota zamanlamasına senkronize çalışır, müzik sayfası gibi sol/sağdan gelir

signal song_started
signal song_finished
signal note_spawned(lane: int, pitch_class: int)
## Boss fazı için gelecekte kullanılacak
@warning_ignore("unused_signal")
signal song_section_changed(section_name: String)
@warning_ignore("unused_signal")
signal boss_phase_started

@export_group("Beat Map")
## Aktif beat map verisi
@export var beat_map: BeatMapData

@export_group("Lane Settings")
## Şeritler arası dikey mesafe (piksel)
@export var lane_spacing: float = 160.0
## Spawn noktasının oyuncudan yatay uzaklığı
@export var spawn_distance_x: float = 1100.0

@export_group("Spawn Logic")
## İki nota bu kadar yakınsa her iki taraftan spawn olur (saniye)
@export var both_sides_threshold: float = 0.15
## Spawn öncesi tolerans — notayı biraz erken tetikle (saniye)
@export var look_ahead: float = 0.05

@export_group("Enemy Types")
## Perde sınıfına göre düşman tipleri (0=Soprano, 1=Mezzo, 2=Alto, 3=Tenor, 4=Bass)
@export var pitch_enemy_types: Array[EnemyData] = []

var enemy_pool: EnemyPool
var _audio_player: AudioStreamPlayer
var _player: Node2D
## Şarkı buff yöneticisi — game.gd tarafından atanır
var song_buff_manager: SongBuffManager

## Beat map cursor — şu anki nota indeksi
var _note_index: int = 0
## Şarkı çalıyor mu
var _is_playing: bool = false
## Şarkı başlangıç zamanı (engine time)
var _song_start_time: float = 0.0
## Son spawn yönü — alternatif için (1=sağ, -1=sol)
var _last_direction: int = 1
## Zorluk çarpanı — game.gd tarafından güncellenir
var difficulty_multiplier: float = 1.0


func _ready() -> void:
	# AudioStreamPlayer oluştur
	_audio_player = AudioStreamPlayer.new()
	_audio_player.bus = "Master"
	add_child(_audio_player)
	_audio_player.finished.connect(_on_song_finished)


## Oyuncuyu tembel yükleme ile bul — ilk kullanımda cache'le
func _ensure_player() -> void:
	if _player:
		return
	_player = get_tree().get_first_node_in_group("player") as Node2D
	if not _player:
		push_warning("MusicSpawner: Player bulunamadı!")


func _process(_delta: float) -> void:
	_ensure_player()
	if not _is_playing or not _player or not enemy_pool:
		return
	if not beat_map or beat_map.notes.is_empty():
		return

	# Şarkı zamanını hesapla
	var current_time: float = _get_song_time()

	# Sıradaki notaları kontrol et ve spawn yap
	while _note_index < beat_map.notes.size():
		var note: NoteEvent = beat_map.notes[_note_index]

		# Nota zamanı henüz gelmediyse dur
		if note.time > current_time + look_ahead:
			break

		# Yön belirle — sonraki nota yakınsa her iki taraftan
		var spawn_both: bool = _check_both_sides(_note_index)
		_spawn_note_enemy(note, spawn_both)
		_note_index += 1


## Şarkıyı başlat
func play_song(map: BeatMapData = null) -> void:
	_ensure_player()
	if map:
		beat_map = map

	if not beat_map or not beat_map.audio_stream:
		push_error("MusicSpawner: Beat map veya audio stream yok!")
		return

	# Notaları sırala
	beat_map.sort_notes_by_time()

	# Sıfırla
	_note_index = 0
	_last_direction = 1
	_is_playing = true
	_song_start_time = Time.get_ticks_msec() / 1000.0

	# Müziği çal
	_audio_player.stream = beat_map.audio_stream
	_audio_player.play()
	song_started.emit()


## Şarkıyı durdur
func stop_song() -> void:
	_is_playing = false
	_audio_player.stop()


## Şarkı zamanını döndür (saniye)
func _get_song_time() -> float:
	if not _audio_player.playing:
		return 0.0
	return _audio_player.get_playback_position()


## Sonraki nota yakın mı kontrol et — her iki taraftan spawn için
func _check_both_sides(current_index: int) -> bool:
	if current_index + 1 >= beat_map.notes.size():
		return false

	var current_note: NoteEvent = beat_map.notes[current_index]
	var next_note: NoteEvent = beat_map.notes[current_index + 1]
	var time_diff: float = absf(next_note.time - current_note.time)

	return time_diff <= both_sides_threshold


## Nota için düşman spawn et
func _spawn_note_enemy(note: NoteEvent, spawn_both: bool) -> void:
	if not _player or not enemy_pool:
		return

	# Global aktif düşman sınırı — çok kalabalıklaşmayı engelle
	# EnemySpawner.max_enemies müzik modunda devre dışı olduğu için,
	# MusicSpawner kendi sınırını GameState.max_enemies üzerinden uygular.
	if GameState.max_enemies > 0 and enemy_pool.get_active_count() >= GameState.max_enemies:
		return

	# Düşman tipini belirle
	var data: EnemyData = _get_enemy_data_for_pitch(note.pitch_class)
	if not data:
		push_warning("MusicSpawner: Pitch class %d için düşman tipi yok!" % note.pitch_class)
		return

	# Şerit Y pozisyonunu hesapla (dünyada sabit)
	var lane_y: float = _get_lane_y(note.lane)

	if spawn_both:
		# Her iki taraftan spawn
		_spawn_at_position(data, lane_y, 1, note.lane)   # Sağdan
		_spawn_at_position(data, lane_y, -1, note.lane)  # Soldan
	else:
		# Tek taraftan — alternatif yön
		_last_direction *= -1
		_spawn_at_position(data, lane_y, _last_direction, note.lane)

	note_spawned.emit(note.lane, note.pitch_class)

	# DEBUG: nota bazlı spawn bilgisi
	GameState._debug_log("H2", "music_spawner.gd:_spawn_note_enemy", "spawn_note_enemy", {
		"time": note.time,
		"lane": note.lane,
		"pitch": note.pitch_class,
		"spawn_both": spawn_both
	})


## Belirli pozisyonda düşman spawn et
func _spawn_at_position(data: EnemyData, lane_y: float, direction: int, _lane: int) -> void:
	var spawn_x: float = _player.global_position.x + (spawn_distance_x * direction)
	var spawn_pos: Vector2 = Vector2(spawn_x, lane_y)

	var total_difficulty: float = difficulty_multiplier * beat_map.base_difficulty
	var enemy: Enemy = enemy_pool.spawn(spawn_pos, data, total_difficulty)
	if not enemy:
		return

	# Şarkı buff'larını düşmana uygula — stat bazlı çarpanlar
	if song_buff_manager and song_buff_manager.is_active():
		_apply_song_enemy_buffs(enemy)

	# Şerit ve davranış bilgilerini düşmana ata
	enemy.lane_y = lane_y
	enemy.spawn_direction = direction

	# Basit davranış karışımı — 1/3 lane-only, 1/3 lane-then-chase, 1/3 pure chase
	var roll: float = randf()
	if roll < 0.33:
		enemy.behaviour_type = Enemy.BehaviourType.LANE_ONLY
	elif roll < 0.66:
		enemy.behaviour_type = Enemy.BehaviourType.LANE_THEN_CHASE
	else:
		enemy.behaviour_type = Enemy.BehaviourType.PURE_CHASE

	enemy.apply_behaviour_settings()


## Şarkı düşman buff'larını tek bir düşmana uygula
func _apply_song_enemy_buffs(enemy: Enemy) -> void:
	if not song_buff_manager:
		return

	# Hız çarpanı
	if song_buff_manager.enemy_speed_multiplier != 1.0:
		enemy.velocity_component.max_speed *= song_buff_manager.enemy_speed_multiplier

	# Can çarpanı
	if song_buff_manager.enemy_health_multiplier != 1.0:
		enemy.health_component.max_health *= song_buff_manager.enemy_health_multiplier
		enemy.health_component.current_health = enemy.health_component.max_health

	# Hasar çarpanı
	if song_buff_manager.enemy_damage_multiplier != 1.0:
		enemy.hitbox.damage *= song_buff_manager.enemy_damage_multiplier


## Şerit Y pozisyonunu hesapla — oyuncuya göre göreli
func _get_lane_y(lane: int) -> float:
	# Lane 0 = üst, Lane 4 = alt
	# Orta şerit (lane 2) = oyuncunun Y pozisyonu
	var offset: float = (lane - 2) * lane_spacing
	if _player:
		return _player.global_position.y + offset
	return offset


## Perde sınıfına göre düşman verisini döndür
func _get_enemy_data_for_pitch(pitch_class: int) -> EnemyData:
	if pitch_class < 0 or pitch_class >= pitch_enemy_types.size():
		# Fallback — ilk tip
		if pitch_enemy_types.is_empty():
			return null
		return pitch_enemy_types[0]
	return pitch_enemy_types[pitch_class]


## Şarkı bittiğinde
func _on_song_finished() -> void:
	_is_playing = false
	song_finished.emit()


## Zorluk güncelle — game.gd'den çağrılır
func update_difficulty(multiplier: float) -> void:
	difficulty_multiplier = multiplier


## Şarkı çalıyor mu — HUD gibi dış sistemler için
func is_playing() -> bool:
	return _is_playing


## Şarkı zamanını döndür — HUD gibi dış sistemler için
func get_song_time() -> float:
	return _get_song_time()


## SongLibrary'den şarkı çal — runtime beat map oluşturur
func play_from_library(library: SongLibrary, song_id: String) -> void:
	if not library:
		push_error("MusicSpawner: SongLibrary referansı yok!")
		return

	var beat_map_data: BeatMapData = library.get_beat_map(song_id)
	if not beat_map_data:
		push_error("MusicSpawner: Beat map oluşturulamadı — song_id: %s" % song_id)
		return

	play_song(beat_map_data)
