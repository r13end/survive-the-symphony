class_name HealthComponent
extends Node

## HP yönetimi, hasar alma, iyileşme ve can yenileme
signal died
signal health_changed(new_health: float, max_health: float)

@export var max_health: float = 100.0
## Saniyede yenilenen can miktarı (baz değer)
@export var base_regen: float = 0.0
## Can yenileme kontrol aralığı (saniye)
@export var regen_tick: float = 1.0

var current_health: float
var _regen_timer: float = 0.0
## Saniyede yenilenen toplam can — PassiveManager tarafından ayarlanır
var regen_per_second: float = 0.0


func _ready() -> void:
	current_health = max_health


func _process(delta: float) -> void:
	# Can yenileme — sadece canlıysa ve regen varsa
	var effective_regen: float = base_regen + regen_per_second
	if effective_regen <= 0.0 or current_health <= 0.0 or current_health >= max_health:
		return

	_regen_timer += delta
	if _regen_timer >= regen_tick:
		_regen_timer -= regen_tick
		heal(effective_regen * regen_tick)


func take_damage(amount: float) -> void:
	if current_health <= 0.0:
		return

	current_health = maxf(current_health - amount, 0.0)
	health_changed.emit(current_health, max_health)

	if current_health <= 0.0:
		died.emit()


func heal(amount: float) -> void:
	if current_health <= 0.0:
		return

	current_health = minf(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)


func get_health_percent() -> float:
	if max_health == 0.0:
		return 0.0
	return current_health / max_health
