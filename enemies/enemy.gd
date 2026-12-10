class_name Enemy
extends CharacterBody2D

## Temel düşman kontrolcüsü — bileşenler ve state machine ile çalışır

signal enemy_died(death_position: Vector2)

@export_group("References")
@onready var velocity_component: VelocityComponent = $VelocityComponent
@onready var health_component: HealthComponent = $HealthComponent
@onready var state_machine: StateMachine = $StateMachine
@onready var sprite: Sprite2D = $Sprite2D
@onready var hitbox: HitboxComponent = $HitboxComponent

var target: Node2D

## Müzik şerit sistemi — MusicSpawner tarafından atanır
## Şerit Y pozisyonu (düşmanın yatay hareket edeceği yükseklik)
var lane_y: float = 0.0
## Spawn yönü (1=sağdan, -1=soldan)
var spawn_direction: int = 1
## Şerit fazında mı — true ise önce yatay hareket, sonra chase
var is_lane_phase: bool = false
## Şerit fazından chase'e geçiş mesafesi (oyuncuya yatay uzaklık)
var lane_chase_threshold: float = 400.0

## Hareket davranış tipi — lane-only / lane-then-chase / pure chase
enum BehaviourType { PURE_CHASE, LANE_THEN_CHASE, LANE_ONLY }
var behaviour_type: int = BehaviourType.LANE_THEN_CHASE


func _ready() -> void:
	add_to_group("enemies")
	health_component.died.connect(_on_died)


func _find_player() -> void:
	# Oyuncuyu grup üzerinden bul ve cache'le
	var player_node: Node = get_tree().get_first_node_in_group("player")
	if player_node is Node2D:
		target = player_node as Node2D


func _on_died() -> void:
	enemy_died.emit(global_position)
	state_machine.transition_to("dead")


## EnemyData'dan statları uygula — difficulty_multiplier ile ölçeklenir
func apply_data(data: EnemyData, difficulty_multiplier: float = 1.0) -> void:
	if not data:
		return
	# Stat ölçekleme — zorluk çarpanı ile
	health_component.max_health = data.max_health * difficulty_multiplier
	health_component.current_health = health_component.max_health
	velocity_component.max_speed = data.move_speed * difficulty_multiplier
	velocity_component.acceleration = data.acceleration
	hitbox.damage = data.contact_damage * difficulty_multiplier
	# Görsel — rastgele texture seç (mono/duo/tail)
	var texture: Texture2D = _get_random_texture(data)
	if texture:
		sprite.texture = texture
		sprite.self_modulate = Color.WHITE
	else:
		sprite.self_modulate = data.color
	sprite.scale = data.sprite_scale


## Rastgele mono/duo/tail texture seç
func _get_random_texture(data: EnemyData) -> Texture2D:
	var textures: Array[Texture2D] = []
	if data.texture_mono:
		textures.append(data.texture_mono)
	if data.texture_duo:
		textures.append(data.texture_duo)
	if data.texture_tail:
		textures.append(data.texture_tail)
	if textures.is_empty():
		return null
	return textures[randi() % textures.size()]


## Object Pool tarafından yeniden kullanım için sıfırla
func reset(spawn_position: Vector2) -> void:
	global_position = spawn_position
	health_component.current_health = health_component.max_health
	velocity_component.velocity = Vector2.ZERO
	visible = true
	# Şerit / davranış bilgileri spawner tarafından atanır
	is_lane_phase = false
	lane_y = 0.0
	spawn_direction = 1
	# Process'leri aç
	set_physics_process(true)
	set_process(true)
	_set_children_processing(true)
	# Collision'ı tekrar aç — body ve hitbox
	collision_layer = 2
	collision_mask = 1
	hitbox.collision_layer = 8
	hitbox.collision_mask = 16
	hitbox.set_deferred("monitorable", true)
	hitbox.set_deferred("monitoring", true)
	_find_player()
	state_machine.transition_to("chase")


## Davranış tipine göre lane/chase parametrelerini uygula
func apply_behaviour_settings() -> void:
	match behaviour_type:
		BehaviourType.PURE_CHASE:
			is_lane_phase = false
		BehaviourType.LANE_THEN_CHASE:
			is_lane_phase = true
			if lane_chase_threshold <= 0.0:
				lane_chase_threshold = 400.0
		BehaviourType.LANE_ONLY:
			is_lane_phase = true
			lane_chase_threshold = -1.0


## Object Pool tarafından devre dışı bırakmak için
func deactivate() -> void:
	visible = false
	set_physics_process(false)
	set_process(false)
	_set_children_processing(false)
	# Body collision kapat
	collision_layer = 0
	collision_mask = 0
	# Hitbox collision kapat
	hitbox.collision_layer = 0
	hitbox.collision_mask = 0
	hitbox.set_deferred("monitorable", false)
	hitbox.set_deferred("monitoring", false)
	velocity_component.velocity = Vector2.ZERO
	global_position = Vector2(-9999, -9999)


## Tüm child node'ların process'ini aç/kapat — performans için
func _set_children_processing(enabled: bool) -> void:
	for child: Node in get_children():
		child.set_process(enabled)
		child.set_physics_process(enabled)
