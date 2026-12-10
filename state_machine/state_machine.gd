class_name StateMachine
extends Node

## Aktif state'i yönetir, geçişleri kontrol eder

@export var initial_state_path: NodePath

var current_state: State
var states: Dictionary = {}


func _ready() -> void:
	# Tüm child State node'larını kaydet
	for child: Node in get_children():
		if child is State:
			states[child.name.to_lower()] = child
			child.state_machine = self

	# İlk state'i NodePath üzerinden bul
	if initial_state_path:
		var node: Node = get_node(initial_state_path)
		if node is State:
			current_state = node as State
	
	# Fallback: ilk child State'i kullan
	if not current_state and states.size() > 0:
		current_state = states.values()[0] as State

	if current_state:
		current_state.enter()


func _process(delta: float) -> void:
	if current_state:
		current_state.update(delta)


func _physics_process(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)


## Yeni state'e geçiş yapar
func transition_to(state_name: String) -> void:
	var new_state: State = states.get(state_name.to_lower()) as State
	if not new_state:
		push_warning("StateMachine: State '%s' bulunamadı!" % state_name)
		return
	if new_state == current_state:
		return

	if current_state:
		current_state.exit()

	current_state = new_state
	current_state.enter()
