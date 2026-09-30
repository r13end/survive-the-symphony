class_name Projectile
extends Area2D

## Genel mermi — düz çizgi, bumerang ve pierce destekler.
## Davranış, dışarıdan set edilen flag'lere göre değişir.

@export_group("Projectile")
@export var speed: float = 800.0
@export var damage: float = 10.0
@export var lifetime: float = 3.0

## Pierce: kaç düşmandan geçebilir (0 = ilk temasta yok olur)
var pierce_count: int = 0

## Bumerang parametreleri — BoomerangAttack tarafından set edilir
var is_boomerang: bool = false
var max_distance: float = 400.0
var return_steer: float = 5.0
var source_node: Node2D  ## Geri dönüş hedefi

var _direction: Vector2 = Vector2.RIGHT
var _timer: float = 0.0
var _distance_traveled: float = 0.0
var _returning: bool = false
var _pierced: int = 0


func setup(direction: Vector2) -> void:
	_direction = direction.normalized()
	rotation = _direction.angle()


func _physics_process(delta: float) -> void:
	# Bumerang geri dönüş yönlendirmesi
	if is_boomerang and _returning and is_instance_valid(source_node):
		var to_source: Vector2 = (source_node.global_position - global_position).normalized()
		_direction = _direction.lerp(to_source, return_steer * delta).normalized()
		rotation = _direction.angle()

	position += _direction * speed * delta
	_distance_traveled += speed * delta

	# Bumerang mesafe kontrolü
	if is_boomerang and not _returning and _distance_traveled >= max_distance:
		_returning = true

	# Bumerang kaynağa döndüyse yok et
	if is_boomerang and _returning and is_instance_valid(source_node):
		if global_position.distance_to(source_node.global_position) < 40.0:
			queue_free()
			return

	# Ömür süresi kontrolü
	_timer += delta
	if _timer >= lifetime:
		queue_free()


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	# Mermi katmanı: Layer 5 (Projectile), düşman hitbox'ını dinler: Layer 4
	collision_layer = 16
	collision_mask = 8
	add_to_group("projectiles")


func _on_area_entered(area: Area2D) -> void:
	var parent: Node = area.get_parent()
	if not parent is Enemy:
		return

	var enemy: Enemy = parent as Enemy
	enemy.health_component.take_damage(damage)

	# Pierce kontrolü
	_pierced += 1
	if _pierced > pierce_count:
		queue_free()
