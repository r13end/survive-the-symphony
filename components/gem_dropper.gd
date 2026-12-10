class_name GemDropper
extends Node

## Düşman öldüğünde belirli şansla XP gem'i düşürür

@export_group("Scene")
@export var gem_scene: PackedScene

@export_group("Drop Rules")
@export var drop_chance: float = 1.0
## Her X düşmanda 1 gem düşür (0 = drop_chance kullan)
@export var drop_every_n_kills: int = 5
## Gem'in spawn offset'i (rastgele dağılım)
@export var scatter_radius: float = 16.0

var _kill_counter: int = 0


## Düşman öldüğünde çağrılır — gem düşürme kararı verir
func try_drop(drop_position: Vector2) -> void:
	if not gem_scene:
		return

	_kill_counter += 1

	var should_drop: bool = false

	if drop_every_n_kills > 0:
		# Her N kill'de bir garanti drop
		if _kill_counter >= drop_every_n_kills:
			should_drop = true
			_kill_counter = 0
	else:
		# Şans bazlı drop
		should_drop = randf() <= drop_chance

	if not should_drop:
		return

	# Fizik callback zincirinde çağrılıyor — defer et
	_spawn_gem.call_deferred(drop_position)


func _spawn_gem(pos: Vector2) -> void:
	var gem: XPGem = gem_scene.instantiate() as XPGem
	if not gem:
		return

	get_tree().current_scene.add_child(gem)
	# Hafif rastgele dağılım
	var offset: Vector2 = Vector2(
		randf_range(-scatter_radius, scatter_radius),
		randf_range(-scatter_radius, scatter_radius)
	)
	gem.global_position = pos + offset
