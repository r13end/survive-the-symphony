class_name LevelSystem
extends Node

## Seviye ve XP yönetimi — gem toplandığında XP kazanılır, seviye atlanır

signal xp_changed(current_xp: int, required_xp: int)
signal leveled_up(new_level: int)
signal max_level_reached

@export_group("Level")
@export var max_level: int = 20

@export_group("XP")
@export var base_xp_required: int = 10
## Her seviyede gereken XP bu kadar artar
@export var xp_growth_per_level: int = 5
## Gem başına kazanılan XP
@export var xp_per_gem: int = 5

var current_level: int = 1
var current_xp: int = 0
var xp_to_next_level: int = 0


func _ready() -> void:
	xp_to_next_level = _calculate_xp_for_level(current_level)


func add_xp(amount: int) -> void:
	if current_level >= max_level:
		return

	current_xp += amount
	xp_changed.emit(current_xp, xp_to_next_level)

	# Birden fazla seviye atlama kontrolü
	while current_xp >= xp_to_next_level and current_level < max_level:
		current_xp -= xp_to_next_level
		current_level += 1
		xp_to_next_level = _calculate_xp_for_level(current_level)
		leveled_up.emit(current_level)

		if current_level >= max_level:
			current_xp = 0
			max_level_reached.emit()
			break

	xp_changed.emit(current_xp, xp_to_next_level)


func collect_gem() -> void:
	add_xp(xp_per_gem)


## Seviye bazlı gereken XP hesapla — lineer artış
func _calculate_xp_for_level(level: int) -> int:
	return base_xp_required + (level - 1) * xp_growth_per_level


func get_xp_percent() -> float:
	if xp_to_next_level == 0:
		return 1.0
	return float(current_xp) / float(xp_to_next_level)
