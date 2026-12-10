class_name AttackContext
extends RefCounted

## Saldırı stratejisine iletilen bağlam verisi — tüm bilgiyi tek objede taşır.
## AbilityManager bu objeyi oluşturur, BaseAttack.execute() bunu alır.

## Saldırıyı yapan node (genelde AbilityManager)
var source: Node2D

## Oyuncunun baktığı yön (son hareket yönü)
var facing_direction: Vector2 = Vector2.RIGHT

## Hedef düşman (nullable — aura/orbit gibi tipler kullanmaz)
var target: Node2D

## Algılama alanındaki tüm düşmanlar
var enemies_in_range: Array[Node2D] = []

## Hesaplanmış toplam hasar (seviye + pasif çarpanlar dahil)
var total_damage: float = 0.0

## Hesaplanmış mermi hızı (pasif çarpan dahil)
var projectile_speed: float = 800.0

## Mermi sayısı (seviye bazlı ekstra dahil)
var projectile_count: int = 1

## Mermiler arası açı farkı (radyan değil, derece)
var spread_angle: float = 15.0

## Yetenek seviyesi
var level: int = 1

## Yetenek verisi referansı
var ability_data: AbilityData

## Sahne ağacı referansı — node oluşturmak için
var scene_tree: SceneTree

## Kalıcı efektler için depolama (orbit node'ları, aura alanı vb.)
var persistent_data: Dictionary = {}
