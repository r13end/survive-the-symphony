extends Node2D

## Ana oyun sahnesi — tüm sistemleri bir araya getirir
## Müzik tabanlı spawn ve klasik spawn modlarını destekler
## Şarkı kütüphanesi entegrasyonu — otomatik beat map oluşturma

@onready var player: Player = $Player
@onready var camera: Camera2D = $Camera2D
@onready var enemy_pool: EnemyPool = $EnemyPool
@onready var enemy_spawner: EnemySpawner = $EnemySpawner
@onready var music_spawner: MusicSpawner = $MusicSpawner
@onready var staff_visual: StaffVisual = $StaffVisual
@onready var song_buff_manager: SongBuffManager = $SongBuffManager
@onready var hud: HUD = $HUD
@onready var game_over_screen: CanvasLayer = $GameOver
@onready var gem_dropper: GemDropper = $GemDropper
@onready var upgrade_manager: UpgradeManager = $UpgradeManager
@onready var upgrade_ui: CanvasLayer = $UpgradeUI

@export_group("Gameplay")
## Her kill'de kazanılan skor
@export var score_per_kill: int = 10

@export_group("Music Mode")
## Müzik modu aktif mi — false ise klasik spawner kullanılır
@export var music_mode_enabled: bool = true
## Başlangıç beat map'i — null ise kütüphaneden okunur
@export var initial_beat_map: BeatMapData

## Oyun başlamadan önce silah seçimi yapılıp yapılmadığı
var _game_started: bool = false

## Şarkı kütüphanesi — runtime'da oluşturulur
var _song_library: SongLibrary
## Şarkı popup'ı — şarkı bittiğinde gösterilir
var _song_popup: SongPopup
## DEBUG: performans takibi için zaman biriktirici
var _debug_perf_accum: float = 0.0


func _ready() -> void:
	# Pool referanslarını ata
	enemy_spawner.enemy_pool = enemy_pool
	music_spawner.enemy_pool = enemy_pool

	# Oyuncu ölüm sinyali
	player.health_component.died.connect(_on_player_died)

	# Düşman öldüğünde gem drop ve skor
	enemy_pool.enemy_killed.connect(_on_enemy_killed)

	# Skor değiştiğinde zorluk ölçeklemesi
	hud.score_changed.connect(_on_score_changed)

	# Seviye atlayınca upgrade seçenekleri göster
	player.level_system.leveled_up.connect(_on_player_leveled_up)

	# UpgradeManager'ı kur
	upgrade_manager.setup(player.ability_manager, player.passive_manager, upgrade_ui)

	# Upgrade UI seçim sinyali
	upgrade_ui.choice_made.connect(_on_upgrade_chosen)

	# Müzik spawner sinyalleri
	music_spawner.song_finished.connect(_on_song_finished)
	music_spawner.song_started.connect(_on_song_started)
	# Nota spawn olduğunda staff çizgisini flaşla
	music_spawner.note_spawned.connect(_on_note_spawned)

	# SongBuffManager kurulumu — oyuncu ve pasif manager referansları
	song_buff_manager.setup(player, player.passive_manager)
	# MusicSpawner'a buff manager referansı ver
	music_spawner.song_buff_manager = song_buff_manager

	# HUD'a MusicSpawner bağlantısını ver — şarkı bilgisi için
	hud.connect_music_spawner(music_spawner)

	# Şarkı kütüphanesini oluştur
	_song_library = SongLibrary.new()
	add_child(_song_library)

	# Şarkı popup'ını oluştur
	_song_popup = SongPopup.new()
	_song_popup.setup(_song_library)
	_song_popup.song_chosen.connect(_on_popup_song_chosen)
	add_child(_song_popup)

	# Oyun başında her iki spawner'ı durdur, silah seçimi göster
	enemy_spawner.set_process(false)
	music_spawner.set_process(false)
	_show_initial_weapon_pick()


func _process(_delta: float) -> void:
	if player:
		camera.global_position = player.global_position

	# DEBUG: her ~0.5 saniyede bir aktif düşman, mermi ve durumları logla
	_debug_perf_accum += _delta
	if _debug_perf_accum >= 0.5:
		_debug_perf_accum = 0.0
		if enemy_pool and music_spawner and enemy_spawner:
			var active_enemies: int = enemy_pool.get_active_count()
			var projectile_count: int = get_tree().get_nodes_in_group("projectiles").size()
			var data: Dictionary = {
				"active_enemies": active_enemies,
				"projectiles": projectile_count,
				"music_playing": music_spawner.is_playing(),
				"enemy_spawner_processing": enemy_spawner.is_processing(),
				"song_time": music_spawner.get_song_time()
			}
			GameState._debug_log("H1", "game.gd:_process", "perf_snapshot", data)


func _on_player_died() -> void:
	# Müzik çalıyorsa durdur ve buff'ları kaldır
	music_spawner.stop_song()
	song_buff_manager.remove_buffs()
	# Popup'ı gizle
	if _song_popup:
		_song_popup.hide_popup()
	game_over_screen.show_game_over(hud._score)


func _on_enemy_killed(death_position: Vector2) -> void:
	hud.add_score(score_per_kill)
	gem_dropper.try_drop(death_position)


func _on_player_leveled_up(new_level: int) -> void:
	upgrade_manager.show_upgrade_choices(new_level)


func _on_upgrade_chosen(choice: Dictionary) -> void:
	upgrade_manager.apply_choice(choice)

	# İlk silah seçildiyse oyunu başlat
	if not _game_started:
		_game_started = true
		_start_spawning()


func _on_score_changed(new_score: int) -> void:
	enemy_spawner.update_difficulty(new_score)
	music_spawner.update_difficulty(enemy_spawner.difficulty_multiplier)


## Oyun başında silah seçim ekranını göster
func _show_initial_weapon_pick() -> void:
	# Seviye 1 silah seçimi — sadece yeni silahlar gösterilir
	upgrade_manager.show_upgrade_choices(1)


## Spawn sistemini başlat — müzik modu veya klasik mod
func _start_spawning() -> void:
	# GameState'den seçilen şarkıyı kontrol et
	var song_id: String = GameState.selected_song_id

	if music_mode_enabled and song_id != "":
		# SongSelect'te önceden hazırlanmış beat map varsa onu kullan
		if GameState.current_beat_map:
			music_spawner.set_process(true)
			music_spawner.play_song(GameState.current_beat_map)
		else:
			# Fallback — kütüphaneden runtime beat map oluştur
			music_spawner.set_process(true)
			music_spawner.play_from_library(_song_library, song_id)
		# Müzik modu aktifken klasik spawner'ı kapat (yalnızca MusicSpawner kullan)
		enemy_spawner.set_process(false)
	elif music_mode_enabled and initial_beat_map:
		# Editörden atanmış beat map — eski yöntem (fallback)
		music_spawner.set_process(true)
		music_spawner.play_song(initial_beat_map)
		enemy_spawner.spawn_interval = 3.0
		enemy_spawner.set_process(true)
	else:
		# Klasik mod — zamanlayıcı tabanlı spawn
		enemy_spawner.set_process(true)


## Şarkı başladığında — buff'ları uygula
func _on_song_started() -> void:
	if music_spawner.beat_map:
		song_buff_manager.apply_buffs(music_spawner.beat_map)


## Şarkı bittiğinde — buff'ları kaldır, popup göster
func _on_song_finished() -> void:
	# Şarkı buff'larını kaldır
	song_buff_manager.remove_buffs()

	# Müzik spawner'ı durdur — yeni şarkı seçilene kadar
	music_spawner.set_process(false)

	# Kütüphanede şarkı varsa popup göster, arada klasik spawner çalışsın
	if _song_library and not _song_library.is_empty():
		_song_popup.show_popup()
		# Popup açıkken klasik spawner yedek olarak çalışsın (yavaş)
		enemy_spawner.spawn_interval = 1.5
		enemy_spawner.set_process(true)
	else:
		# Kütüphane boşsa klasik spawner tam hızda devralır
		enemy_spawner.spawn_interval = 1.0
		enemy_spawner.set_process(true)


## Popup'dan şarkı seçildi — yeni şarkı çal
func _on_popup_song_chosen(song_id: String) -> void:
	if not _game_started:
		return

	# Yeni şarkıyı çal
	music_spawner.set_process(true)
	music_spawner.play_from_library(_song_library, song_id)

	# Klasik spawner'ı yedek moda al
	enemy_spawner.spawn_interval = 3.0


## Nota spawn olduğunda staff çizgisini flaşla
func _on_note_spawned(lane: int, pitch_class: int) -> void:
	staff_visual.flash_lane(lane, pitch_class)


## Yeni şarkı yükle ve çal — dışarıdan çağrılabilir
func play_new_song(beat_map: BeatMapData) -> void:
	if not _game_started:
		return

	music_spawner.set_process(true)
	music_spawner.play_song(beat_map)
