extends CanvasLayer

## Pause Menü — ESC ile aç/kapa, Resume / Restart / Quit

@onready var panel: Control = $PausePanel
@onready var resume_button: Button = $PausePanel/CenterContainer/VBoxContainer/ResumeButton
@onready var restart_button: Button = $PausePanel/CenterContainer/VBoxContainer/RestartButton
@onready var quit_button: Button = $PausePanel/CenterContainer/VBoxContainer/QuitButton


func _ready() -> void:
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	panel.visible = false
	# Pause menü input'u her zaman çalışsın
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _toggle_pause() -> void:
	var is_paused: bool = not get_tree().paused
	get_tree().paused = is_paused
	panel.visible = is_paused


func _on_resume_pressed() -> void:
	get_tree().paused = false
	panel.visible = false


func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
