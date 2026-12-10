extends CanvasLayer

## Seviye atlayınca gösterilen yetenek seçim paneli

signal choice_made(choice: Dictionary)

@onready var panel: Control = $UpgradePanel
@onready var button_container: VBoxContainer = $UpgradePanel/CenterContainer/VBoxContainer/ButtonContainer

var _current_choices: Array[Dictionary] = []


func _ready() -> void:
	panel.visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func show_choices(options: Array[Dictionary]) -> void:
	_current_choices = options
	_clear_buttons()

	for i: int in range(options.size()):
		var option: Dictionary = options[i]
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(480, 80)
		btn.text = "%s\n%s" % [option["label"], option.get("description", "")]

		# Buton font boyutu
		btn.add_theme_font_size_override("font_size", 22)
		btn.pressed.connect(_on_choice_pressed.bind(i))
		button_container.add_child(btn)

	panel.visible = true


func _on_choice_pressed(index: int) -> void:
	if index < 0 or index >= _current_choices.size():
		return

	var chosen: Dictionary = _current_choices[index]
	panel.visible = false
	_clear_buttons()
	choice_made.emit(chosen)


func _clear_buttons() -> void:
	for child: Node in button_container.get_children():
		child.queue_free()
