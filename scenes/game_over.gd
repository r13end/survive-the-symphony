extends CanvasLayer

## Game Over ekranı — oyuncu ölünce gösterilir
## Butonlar doğrudan reload/change_scene çağırıyor; sinyal kullanılmıyorsa kaldırıldı

@onready var panel: Control = $GameOverPanel
@onready var restart_button: Button = $GameOverPanel/CenterContainer/VBoxContainer/RestartButton
@onready var quit_button: Button = $GameOverPanel/CenterContainer/VBoxContainer/QuitButton
@onready var score_label: Label = $GameOverPanel/CenterContainer/VBoxContainer/ScoreLabel


func _ready() -> void:
	restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	panel.visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func show_game_over(final_score: int) -> void:
	score_label.text = "Score: %d" % final_score
	panel.visible = true
	get_tree().paused = true


func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
