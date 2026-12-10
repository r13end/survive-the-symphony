class_name EnemyDeadState
extends State

## Düşman öldüğünde — devre dışı bırakılır (pool'a geri döner)

var enemy: Enemy


func enter() -> void:
	enemy = owner as Enemy
	enemy.deactivate()
