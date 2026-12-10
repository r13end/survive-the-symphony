class_name BaseAttack
extends Resource

## Soyut saldırı stratejisi — tüm silah tipleri bunu extend eder.
## Yeni silah eklemek için: bu sınıfı extend et, execute() ve cleanup() yaz.

## AbilityManager tarafından çağrılır — saldırıyı gerçekleştir
@warning_ignore("unused_parameter")
func execute(ctx: AttackContext) -> void:
	push_error("BaseAttack.execute() çağrıldı — alt sınıf override etmeli!")


## Yetenek kaldırıldığında temizlik (orbit, aura gibi kalıcı efektler için)
@warning_ignore("unused_parameter")
func cleanup(ctx: AttackContext) -> void:
	pass


## Seviye atladığında güncelleme (orbit sayısı artırma vb.)
@warning_ignore("unused_parameter")
func on_upgrade(ctx: AttackContext) -> void:
	pass


## Yetenek ilk eklendiğinde başlatma (kalıcı node'lar oluşturma vb.)
@warning_ignore("unused_parameter")
func on_activate(ctx: AttackContext) -> void:
	pass


## Yardımcı: Düşmana hasar ver — null-safe
func _deal_damage_to(enemy: Node2D, damage: float) -> void:
	if not is_instance_valid(enemy):
		return
	if enemy.has_node("HealthComponent"):
		var hc: Node = enemy.get_node("HealthComponent")
		if hc.has_method("take_damage"):
			hc.take_damage(damage)


## Yardımcı: Düşmanı geri it
func _apply_knockback(enemy: Node2D, origin: Vector2, force: float) -> void:
	if not is_instance_valid(enemy):
		return
	if enemy.has_node("VelocityComponent"):
		var vc: Node = enemy.get_node("VelocityComponent")
		var dir: Vector2 = (enemy.global_position - origin).normalized()
		vc.velocity += dir * force
