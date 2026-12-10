class_name VelocityComponent
extends Node

## Hareket fiziği: hızlanma, sürtünme, max hız

@export_group("Movement")
@export var max_speed: float = 480.0
@export var acceleration: float = 3200.0
@export var friction: float = 2400.0

var velocity: Vector2 = Vector2.ZERO


func accelerate_in_direction(direction: Vector2, delta: float) -> void:
	if direction == Vector2.ZERO:
		return
	# Yön normalize edilir, çapraz hareket düzeltmesi
	velocity = velocity.move_toward(direction.normalized() * max_speed, acceleration * delta)


func decelerate(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, friction * delta)


func move(body: CharacterBody2D) -> void:
	body.velocity = velocity
	body.move_and_slide()
	velocity = body.velocity


func accelerate_toward_point(global_pos: Vector2, origin: Vector2, delta: float) -> void:
	var direction: Vector2 = (global_pos - origin).normalized()
	accelerate_in_direction(direction, delta)
