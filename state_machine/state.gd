class_name State
extends Node

## Temel State sınıfı — tüm state'ler bundan türer
## Sanal fonksiyonlar alt sınıflarda override edilir

# StateMachine tarafından atanır
var state_machine: StateMachine


## State'e girildiğinde çağrılır
func enter() -> void:
	pass


## State'den çıkıldığında çağrılır
func exit() -> void:
	pass


## _process(delta) karşılığı — görsel güncellemeler
func update(_delta: float) -> void:
	pass


## _physics_process(delta) karşılığı — fizik güncellemeleri
func physics_update(_delta: float) -> void:
	pass
