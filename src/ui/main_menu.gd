extends Control
class_name MainMenu

@onready var dice_viewport: SubViewport = $DiceViewportContainer/DiceViewport
@onready var dice_preview: DicePreview = $DiceViewportContainer/DiceViewport/DicePreview
@onready var start_button: Button = $UI/StartButton

var _current_face_values: Dictionary = {}

func _ready() -> void:
	_randomize_dice()
	
	start_button.pressed.connect(_on_start_pressed)

func _randomize_dice() -> void:
	var values := [1, 2, 3, 4, 5, 6]
	values.shuffle()
	
	_current_face_values = {
		"top": values[0],
		"bottom": values[1],
		"front": values[2],
		"back": values[3],
		"left": values[4],
		"right": values[5]
	}
	
	dice_preview.set_face_values(_current_face_values)

func _on_start_pressed() -> void:
	var main_scene := preload("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main_scene)
	
	await get_tree().process_frame
	
	var game_manager = main_scene.get_node_or_null("GameManager")
	if game_manager:
		var rolling_cube = main_scene.get_node_or_null("RollingCube")
		if rolling_cube:
			rolling_cube.set_all_faces(
				_current_face_values["top"],
				_current_face_values["bottom"],
				_current_face_values["front"],
				_current_face_values["back"],
				_current_face_values["left"],
				_current_face_values["right"]
			)
		
		if game_manager.has_method("start_top_value_mode"):
			game_manager.start_top_value_mode()
	
	queue_free()
