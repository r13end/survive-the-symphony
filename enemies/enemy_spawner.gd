class_name EnemySpawner
extends Node

## Belirli aralıklarla düşman spawn eder — farklı tipler, zorluk ölçeklemesi

@export_group("Spawning")
@export var spawn_interval: float = 1.0
@export var spawn_radius: float = 1200.0
@export var max_enemies: int = 80

@export_group("Enemy Types")
## Spawn havuzundaki düşman tipleri
@export var enemy_types: Array[EnemyData] = []

@export_group("Difficulty Scaling")
## Kaç skorda bir zorluk artar
@export var score_per_tier: int = 3000
## Her tier'da statlar yüzde kaç artar (0.10 = %10)
@export var scaling_per_tier: float = 0.10

var enemy_pool: EnemyPool
var _timer: float = 0.0
var _player: Node2D
## Mevcut zorluk çarpanı — game.gd tarafından güncellenir
var difficulty_multiplier: float = 1.0
## Mevcut zorluk tier'ı
var _current_tier: int = 0

## Toplam spawn ağırlığı cache'i — her tier değişiminde yeniden hesaplanır
var _total_weight: float = 0.0
var _eligible_types: Array[EnemyData] = []


func _ready() -> void:
	# Bir frame bekle — Game._ready() pool referansını atasın
	await get_tree().process_frame
	# GameState analizinden gelen maksimum düşman sayısını uygula (varsa)
	if GameState.max_enemies > 0:
		max_enemies = GameState.max_enemies
	_player = get_tree().get_first_node_in_group("player") as Node2D
	if not _player:
		push_warning("EnemySpawner: Player bulunamadı!")
	if not enemy_pool:
		push_warning("EnemySpawner: enemy_pool atanmamış!")
	_recalculate_eligible_types()


func _process(delta: float) -> void:
	if not _player or not enemy_pool:
		return

	_timer += delta
	if _timer < spawn_interval:
		return

	_timer -= spawn_interval

	if enemy_pool.get_active_count() >= max_enemies:
		return

	# Ağırlıklı rastgele düşman tipi seç
	var data: EnemyData = _pick_random_type()
	var spawn_pos: Vector2 = _get_random_spawn_position()
	enemy_pool.spawn(spawn_pos, data, difficulty_multiplier)


## Skor değiştiğinde zorluk tier'ını güncelle
func update_difficulty(current_score: int) -> void:
	if score_per_tier <= 0:
		return

	var new_tier: int = int(current_score / score_per_tier)
	if new_tier == _current_tier:
		return

	_current_tier = new_tier
	# Zorluk çarpanı: 1.0 + (tier * scaling)
	difficulty_multiplier = 1.0 + (_current_tier * scaling_per_tier)
	_recalculate_eligible_types()


## Mevcut tier'a uygun düşman tiplerini filtrele ve ağırlık toplamını hesapla
func _recalculate_eligible_types() -> void:
	_eligible_types.clear()
	_total_weight = 0.0

	for data: EnemyData in enemy_types:
		if data.min_difficulty_tier <= _current_tier:
			_eligible_types.append(data)
			_total_weight += data.spawn_weight

	if _eligible_types.is_empty():
		push_warning("EnemySpawner: Uygun düşman tipi yok!")


## Ağırlıklı rastgele seçim
func _pick_random_type() -> EnemyData:
	if _eligible_types.is_empty():
		return null
	if _eligible_types.size() == 1:
		return _eligible_types[0]

	var roll: float = randf() * _total_weight
	var cumulative: float = 0.0

	for data: EnemyData in _eligible_types:
		cumulative += data.spawn_weight
		if roll <= cumulative:
			return data

	# Fallback — yuvarlama hatası durumunda
	return _eligible_types[-1]


## Oyuncunun etrafında rastgele bir nokta seç (ekran dışı)
func _get_random_spawn_position() -> Vector2:
	var angle: float = randf() * TAU
	var offset: Vector2 = Vector2(cos(angle), sin(angle)) * spawn_radius
	return _player.global_position + offset
