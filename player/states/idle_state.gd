class_name PlayerIdleState
extends State

## Oyuncu hareketsizken — sürtünme uygular, input gelince Move'a geçer

var player: Player


func enter() -> void:
	player = owner as Player


func physics_update(delta: float) -> void:
	player.velocity_component.decelerate(delta)
	player.velocity_component.move(player)

	# Hareket input'u varsa MoveState'e geç
	var direction: Vector2 = player.get_input_direction()
	if direction != Vector2.ZERO:
		state_machine.transition_to("move")
