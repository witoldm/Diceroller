extends Control
class_name WinScreen

signal play_again_pressed
signal return_to_menu_pressed

@onready var play_again_button: Button = $Panel/VBox/PlayAgainButton
@onready var menu_button: Button = $Panel/VBox/MenuButton

func _ready() -> void:
	play_again_button.pressed.connect(_on_play_again)
	menu_button.pressed.connect(_on_return_to_menu)
	
	modulate.a = 0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.5)

func _on_play_again() -> void:
	play_again_pressed.emit()
	queue_free()

func _on_return_to_menu() -> void:
	return_to_menu_pressed.emit()
	queue_free()
