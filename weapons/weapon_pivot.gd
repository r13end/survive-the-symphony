class_name WeaponPivot
extends Node2D

## En yakın düşmanı bulur ve otomatik ateş eder

@export_group("Weapon")
@export var projectile_scene: PackedScene
@export var fire_rate: float = 0.5
@export var detection_radius: float = 480.0

@onready var detection_area: Area2D = $DetectionArea
@onready var fire_timer: Timer = $FireTimer

var _nearest_enemy: Node2D
var _enemies_in_range: Array[Node2D] = []


func _ready() -> void:
	detection_area.area_entered.connect(_on_area_entered)
	detection_area.area_exited.connect(_on_area_exited)
	fire_timer.wait_time = fire_rate
	fire_timer.timeout.connect(_on_fire_timer_timeout)
	fire_timer.start()


func _process(_delta: float) -> void:
	_update_nearest_enemy()

	# Silahı en yakın düşmana doğru çevir
	if _nearest_enemy:
		look_at(_nearest_enemy.global_position)


func _update_nearest_enemy() -> void:
	# Geçersiz referansları temizle
	_enemies_in_range = _enemies_in_range.filter(
		func(e: Node2D) -> bool: return is_instance_valid(e) and e.visible
	)

	_nearest_enemy = null
	var min_dist: float = INF

	for enemy: Node2D in _enemies_in_range:
		var dist: float = global_position.distance_squared_to(enemy.global_position)
		if dist < min_dist:
			min_dist = dist
			_nearest_enemy = enemy


func _on_area_entered(area: Area2D) -> void:
	# HitboxComponent düşmana ait — parent'ı düşman
	var body: Node2D = area.get_parent() as Node2D
	if body is Enemy:
		_enemies_in_range.append(body)


func _on_area_exited(area: Area2D) -> void:
	var body: Node2D = area.get_parent() as Node2D
	if body:
		_enemies_in_range.erase(body)


func _on_fire_timer_timeout() -> void:
	if not _nearest_enemy or not projectile_scene:
		return

	_fire_at(_nearest_enemy)


func _fire_at(target: Node2D) -> void:
	var projectile: Projectile = projectile_scene.instantiate() as Projectile
	# Mermiyi sahneye ekle (silahın altına değil, dünya koordinatlarında)
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position

	var direction: Vector2 = (target.global_position - global_position).normalized()
	projectile.setup(direction)
