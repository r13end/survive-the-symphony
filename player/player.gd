class_name Player
extends CharacterBody2D

## Ana oyuncu kontrolcüsü — bileşenler ve state machine ile çalışır

@onready var velocity_component: VelocityComponent = $VelocityComponent
@onready var health_component: HealthComponent = $HealthComponent
@onready var state_machine: StateMachine = $StateMachine
@onready var sprite: Sprite2D = $Sprite2D
@onready var level_system: LevelSystem = $LevelSystem
@onready var ability_manager: AbilityManager = $AbilityManager
@onready var passive_manager: PassiveManager = $PassiveManager


func _ready() -> void:
	add_to_group("player")
	health_component.died.connect(_on_died)


func get_input_direction() -> Vector2:
	var direction: Vector2 = Input.get_vector(
		"move_left", "move_right", "move_up", "move_down"
	)
	return direction


func _on_died() -> void:
	state_machine.transition_to("dead")
