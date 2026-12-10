class_name HUD
extends CanvasLayer

## Müzik temalı HUD — HP, XP, skor, seviye ve şarkı bilgisi gösterir

signal score_changed(new_score: int)

## Sol üst panel — sağlık, XP, skor
@onready var health_bar: ProgressBar = $TopLeft/VBox/HealthRow/HealthBar
@onready var health_label: Label = $TopLeft/VBox/HealthRow/HealthLabel
@onready var xp_bar: ProgressBar = $TopLeft/VBox/XPRow/XPBar
@onready var level_label: Label = $TopLeft/VBox/XPRow/LevelBadge
@onready var score_label: Label = $TopLeft/VBox/ScoreRow/ScoreLabel

## Üst orta — şarkı bilgisi
@onready var song_title_label: Label = $TopCenter/SongTitle
@onready var song_progress_bar: ProgressBar = $TopCenter/SongProgress

var _score: int = 0

## MusicSpawner referansı — game.gd tarafından atanır
var _music_spawner: MusicSpawner


func _ready() -> void:
	# Şarkı bilgisini başlangıçta gizle
	song_title_label.text = ""
	song_progress_bar.visible = false

	# Oyuncu sinyallerini dinle
	var player: Node = get_tree().get_first_node_in_group("player")
	if not player:
		return

	if player.has_node("HealthComponent"):
		var hc: HealthComponent = player.get_node("HealthComponent") as HealthComponent
		hc.health_changed.connect(_on_health_changed)
		health_bar.max_value = hc.max_health
		health_bar.value = hc.current_health
		health_label.text = str(int(hc.current_health))

	if player.has_node("LevelSystem"):
		var ls: LevelSystem = player.get_node("LevelSystem") as LevelSystem
		ls.xp_changed.connect(_on_xp_changed)
		ls.leveled_up.connect(_on_leveled_up)
		ls.max_level_reached.connect(_on_max_level)
		_update_level_display(ls.current_level)
		xp_bar.max_value = ls.xp_to_next_level
		xp_bar.value = ls.current_xp


func _process(_delta: float) -> void:
	# Şarkı ilerleme çubuğunu güncelle
	_update_song_progress()


## MusicSpawner bağlantısını kur — game.gd'den çağrılır
func connect_music_spawner(spawner: MusicSpawner) -> void:
	_music_spawner = spawner
	_music_spawner.song_started.connect(_on_song_started)
	_music_spawner.song_finished.connect(_on_song_finished)


func _on_health_changed(new_health: float, max_health: float) -> void:
	health_bar.max_value = max_health
	health_bar.value = new_health
	health_label.text = str(int(new_health))


func _on_xp_changed(current_xp: int, required_xp: int) -> void:
	xp_bar.max_value = required_xp
	xp_bar.value = current_xp


func _on_leveled_up(new_level: int) -> void:
	_update_level_display(new_level)


func _on_max_level() -> void:
	xp_bar.value = xp_bar.max_value
	level_label.text = "MAX"


func _update_level_display(level: int) -> void:
	level_label.text = "Lv.%d" % level


func add_score(amount: int) -> void:
	_score += amount
	score_label.text = str(_score)
	score_changed.emit(_score)


## Şarkı başladığında — başlık ve ilerleme çubuğu göster
func _on_song_started() -> void:
	if not _music_spawner or not _music_spawner.beat_map:
		return

	song_title_label.text = _music_spawner.beat_map.song_name
	song_progress_bar.visible = true
	song_progress_bar.value = 0.0


## Şarkı bittiğinde — bilgiyi gizle
func _on_song_finished() -> void:
	song_title_label.text = ""
	song_progress_bar.visible = false


## Şarkı ilerleme çubuğunu güncelle
func _update_song_progress() -> void:
	if not _music_spawner:
		return
	if not _music_spawner.is_playing():
		return
	if not _music_spawner.beat_map:
		return

	var duration: float = _music_spawner.beat_map.get_duration()
	if duration <= 0.0:
		return

	var current_time: float = _music_spawner.get_song_time()
	song_progress_bar.value = clampf(current_time / duration, 0.0, 1.0)
