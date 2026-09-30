class_name EnemyPool
extends Node

## Object Pooling — düşman instance'larını yeniden kullanır, performans için kritik

signal enemy_killed(death_position: Vector2)

@export_group("Pool")
@export var enemy_scene: PackedScene
@export var pool_size: int = 50

var _pool: Array[Enemy] = []
var _is_ready: bool = false


func _ready() -> void:
	if not enemy_scene:
		push_error("EnemyPool: enemy_scene atanmamış!")
		return
	# GameState analizinden gelen havuz boyutunu uygula (varsa)
	if GameState.enemy_pool_size > 0:
		pool_size = GameState.enemy_pool_size
	# Prewarm'ı bir frame sonra yap — tüm sahne hazır olsun
	call_deferred("_prewarm")


## Havuzu önceden doldur
func _prewarm() -> void:
	for i: int in range(pool_size):
		var enemy: Enemy = enemy_scene.instantiate() as Enemy
		if not enemy:
			push_error("EnemyPool: enemy instantiate başarısız!")
			return
		add_child(enemy)
		enemy.enemy_died.connect(_on_enemy_died)
		_pool.append(enemy)

	# Tüm enemy'ler eklendikten sonra bir frame daha bekle, sonra deaktive et
	await get_tree().process_frame

	for enemy: Enemy in _pool:
		enemy.deactivate()

	_is_ready = true


## Havuzdan bir düşman al, data uygula ve aktifleştir
func spawn(spawn_position: Vector2, data: EnemyData = null, difficulty_multiplier: float = 1.0) -> Enemy:
	if not _is_ready:
		return null

	# Pasif düşman bul
	for enemy: Enemy in _pool:
		if not enemy.visible:
			if data:
				enemy.apply_data(data, difficulty_multiplier)
			enemy.reset(spawn_position)
			# DEBUG: havuzdan spawn
			GameState._debug_log("H3", "enemy_pool.gd:spawn", "spawn_from_pool", {
				"active_count": get_active_count(),
				"pool_size": _pool.size()
			})
			return enemy

	# Havuz doluysa yeni instance oluştur (dinamik genişleme)
	var enemy: Enemy = enemy_scene.instantiate() as Enemy
	add_child(enemy)
	enemy.enemy_died.connect(_on_enemy_died)
	_pool.append(enemy)
	if data:
		enemy.apply_data(data, difficulty_multiplier)
	# call_deferred yerine doğrudan çağır — lane property'leri reset sonrası atanmalı
	enemy.reset(spawn_position)
	# DEBUG: havuz genişletildi
	GameState._debug_log("H3", "enemy_pool.gd:spawn", "spawn_new_instance", {
		"active_count": get_active_count(),
		"pool_size": _pool.size()
	})
	return enemy


func _on_enemy_died(death_position: Vector2) -> void:
	enemy_killed.emit(death_position)


## Aktif düşman sayısını döndür
func get_active_count() -> int:
	var count: int = 0
	for enemy: Enemy in _pool:
		if enemy.visible:
			count += 1
	return count
