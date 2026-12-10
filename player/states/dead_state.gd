class_name PlayerDeadState
extends State

## Oyuncu öldüğünde — hareket durur, game over tetiklenir

var player: Player


func enter() -> void:
	player = owner as Player
	player.velocity_component.velocity = Vector2.ZERO
	# Sadece hareketi durdur, process'i kapatma — Game Over UI çalışmalı
	player.velocity_component.move(player)
