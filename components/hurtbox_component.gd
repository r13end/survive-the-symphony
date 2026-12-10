class_name HurtboxComponent
extends Area2D

## Hasar alan bölge — Hitbox ile temas ettiğinde HealthComponent'e hasar iletir

@export var health_component_path: NodePath
@export var invincibility_duration: float = 0.5

var _health_component: HealthComponent
var _is_invincible: bool = false


func _ready() -> void:
	if health_component_path:
		_health_component = get_node(health_component_path) as HealthComponent
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if _is_invincible:
		return
	if not area is HitboxComponent:
		return
	if not _health_component:
		return

	var hitbox: HitboxComponent = area as HitboxComponent
	_health_component.take_damage(hitbox.damage)
	_start_invincibility()


## Kısa süreli dokunulmazlık — sürekli hasar almayı engeller
func _start_invincibility() -> void:
	_is_invincible = true
	await get_tree().create_timer(invincibility_duration).timeout
	_is_invincible = false
