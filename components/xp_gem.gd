class_name XPGem
extends Area2D

## Düşmandan düşen XP gem'i — oyuncu toplar, LevelSystem'e XP ekler

@export_group("Movement")
@export var move_speed: float = 640.0

@export_group("Pickup")
@export var pickup_radius: float = 128.0
@export var magnet_radius: float = 240.0

@export_group("Lifetime")
@export var lifetime: float = 15.0

var _player: Node2D
var _is_magnetized: bool = false
var _timer: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	_player = get_tree().get_first_node_in_group("player") as Node2D


func _process(delta: float) -> void:
	if not _player:
		return

	_timer += delta
	if _timer >= lifetime:
		queue_free()
		return

	var dist: float = global_position.distance_to(_player.global_position)

	# Mıknatıs mesafesine girince çekilmeye başla
	if dist < magnet_radius:
		_is_magnetized = true

	if _is_magnetized:
		var direction: Vector2 = (_player.global_position - global_position).normalized()
		global_position += direction * move_speed * delta

	# Toplama mesafesine gelince XP ver
	if dist < pickup_radius:
		_collect()


func _collect() -> void:
	if not _player:
		queue_free()
		return

	# Oyuncunun LevelSystem'ine eriş
	if _player.has_node("LevelSystem"):
		var level_system: LevelSystem = _player.get_node("LevelSystem") as LevelSystem
		level_system.collect_gem()

	queue_free()
