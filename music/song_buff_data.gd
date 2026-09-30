class_name SongBuffData
extends Resource

## Tek bir şarkı buff/debuff girişi — hedef (oyuncu/düşman) ve stat çarpanı

enum TargetType { PLAYER, ENEMY }
enum BuffStat { DAMAGE, SPEED, MAX_HEALTH, ATTACK_SPEED, HEALTH_REGEN, PROJECTILE_SPEED }

@export_group("Target")
## Bu buff kimi etkiler
@export var target: TargetType = TargetType.PLAYER

@export_group("Effect")
## Etkilenen stat
@export var stat: BuffStat = BuffStat.DAMAGE
## Çarpan değeri (1.3 = +%30, 0.8 = -%20, 1.0 = değişiklik yok)
@export var multiplier: float = 1.0
## Düz bonus (HP regen gibi çarpan değil toplam değer)
@export var flat_bonus: float = 0.0
