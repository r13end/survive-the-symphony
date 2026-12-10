class_name PlayerMoveState
extends State

## Oyuncu hareket halindeyken — yön input'una göre hızlanır

var player: Player


func enter() -> void:
	player = owner as Player


func physics_update(delta: float) -> void:
	var direction: Vector2 = player.get_input_direction()

	if direction == Vector2.ZERO:
		state_machine.transition_to("idle")
		return

	player.velocity_component.accelerate_in_direction(direction, delta)
	player.velocity_component.move(player)

	# Sprite yön çevirme
	if direction.x != 0.0:
		player.sprite.flip_h = direction.x < 0.0
