extends Control
class_name DiceCustomizer

signal customization_complete(face_values: Dictionary, start_basis: Basis)

@onready var dice_viewport_container: SubViewportContainer = $DiceViewportContainer
@onready var dice_viewport: SubViewport = $DiceViewportContainer/DiceViewport
@onready var dice_preview: DicePreview = $DiceViewportContainer/DiceViewport/DicePreview
@onready var face_buttons_container: HBoxContainer = $UI/FaceButtons
@onready var face_select_buttons: HBoxContainer = $UI/FaceSelectButtons
@onready var selected_face_label: Label = $UI/SelectedFaceLabel
@onready var start_button: Button = $UI/BottomButtons/StartButton
@onready var clear_button: Button = $UI/BottomButtons/ClearButton
@onready var rotation_buttons: HBoxContainer = $UI/RotationButtons

var _selected_face: String = ""
var _face_values: Dictionary = {
	"top": 1,
	"bottom": 6,
	"front": 2,
	"back": 5,
	"left": 3,
	"right": 4
}

var _face_button_names: Dictionary = {
	"top": "SelectTop",
	"bottom": "SelectBottom",
	"front": "SelectFront",
	"back": "SelectBack",
	"left": "SelectLeft",
	"right": "SelectRight"
}

var _color_normal := Color(0.2, 0.2, 0.25)
var _color_used := Color(0.15, 0.35, 0.15)
var _color_selected := Color(0.4, 0.3, 0.1)

func _ready() -> void:
	_setup_ui()
	_connect_signals()
	_update_dice_visuals()
	_update_face_buttons_visuals()
	_update_value_buttons_visuals()
	

func _setup_ui() -> void:
	pass

func _connect_signals() -> void:
	for i in range(1, 7):
		var btn: Button = face_buttons_container.get_node_or_null("Value" + str(i))
		if btn:
			btn.pressed.connect(_on_value_button_pressed.bind(i))
	
	if clear_button:
		clear_button.pressed.connect(_on_clear_pressed)
	if start_button:
		start_button.pressed.connect(_on_start_pressed)
	
	var rotate_left := rotation_buttons.get_node_or_null("RotateLeft")
	var rotate_right := rotation_buttons.get_node_or_null("RotateRight")
	var rotate_up := rotation_buttons.get_node_or_null("RotateUp")
	var rotate_down := rotation_buttons.get_node_or_null("RotateDown")
	
	if rotate_left:
		rotate_left.pressed.connect(_on_rotate.bind(Vector3.UP, -PI/2))
	if rotate_right:
		rotate_right.pressed.connect(_on_rotate.bind(Vector3.UP, PI/2))
	if rotate_up:
		rotate_up.pressed.connect(_on_rotate.bind(Vector3.RIGHT, -PI/2))
	if rotate_down:
		rotate_down.pressed.connect(_on_rotate.bind(Vector3.RIGHT, PI/2))
	
	if dice_preview:
		dice_preview.face_clicked.connect(_on_face_clicked)
	
	var face_names := ["top", "bottom", "front", "back", "left", "right"]
	var button_names := ["SelectTop", "SelectBottom", "SelectFront", "SelectBack", "SelectLeft", "SelectRight"]
	for i in range(face_names.size()):
		var btn: Button = face_select_buttons.get_node_or_null(button_names[i])
		if btn:
			btn.pressed.connect(_on_face_clicked.bind(face_names[i]))

func _on_face_clicked(face_name: String) -> void:
	_selected_face = face_name
	selected_face_label.text = "Selected: " + face_name.to_upper()
	dice_preview.highlight_face(face_name)
	_update_face_buttons_visuals()

func _on_value_button_pressed(value: int) -> void:
	if _selected_face.is_empty():
		return
	
	for face in _face_values:
		if _face_values[face] == value and face != _selected_face:
			_face_values[face] = 0
	
	_face_values[_selected_face] = value
	_update_dice_visuals()
	_update_face_buttons_visuals()
	_update_value_buttons_visuals()

func _on_clear_pressed() -> void:
	for face in _face_values:
		_face_values[face] = 0
	_selected_face = ""
	selected_face_label.text = "Select a face:"
	dice_preview.clear_highlight()
	_update_dice_visuals()
	_update_face_buttons_visuals()
	_update_value_buttons_visuals()

func _on_start_pressed() -> void:
	var all_set := true
	for face in _face_values:
		if _face_values[face] == 0:
			all_set = false
			break
	
	if not all_set:
		push_warning("Not all faces have values assigned!")
		selected_face_label.text = "Assign all 6 values first!"
		return
	
	customization_complete.emit(_face_values, dice_preview.get_current_basis())
	
	_start_game()

func _on_rotate(axis: Vector3, angle: float) -> void:
	dice_preview.rotate_dice(axis, angle)

func _start_game() -> void:
	var main_scene := preload("res://scenes/main.tscn").instantiate()
	
	get_tree().root.add_child(main_scene)
	
	await get_tree().process_frame
	
	var rolling_cube: RollingCube = main_scene.get_node_or_null("RollingCube")
	if rolling_cube:
		rolling_cube.set_all_faces(
			_face_values["top"],
			_face_values["bottom"],
			_face_values["front"],
			_face_values["back"],
			_face_values["left"],
			_face_values["right"]
		)
		rolling_cube._cube_mesh.transform.basis = dice_preview.get_current_basis()
		print("Dice configured: ", _face_values)
	
	queue_free()

func _update_dice_visuals() -> void:
	dice_preview.set_face_values(_face_values)

func _update_face_buttons_visuals() -> void:
	var face_labels := {
		"top": "TOP",
		"bottom": "BTM",
		"front": "FRT",
		"back": "BCK",
		"left": "LFT",
		"right": "RGT"
	}
	
	for face_name in _face_button_names:
		var btn: Button = face_select_buttons.get_node_or_null(_face_button_names[face_name])
		if not btn:
			continue
		
		var value: int = _face_values[face_name]
		var label: String = face_labels[face_name]
		
		if value > 0:
			btn.text = label + ": " + str(value)
		else:
			btn.text = label + ": -"
		
		if face_name == _selected_face:
			btn.add_theme_color_override("font_color", Color.YELLOW)
		elif value > 0:
			btn.add_theme_color_override("font_color", Color.GREEN)
		else:
			btn.remove_theme_color_override("font_color")

func _update_value_buttons_visuals() -> void:
	var used_values: Array[int] = []
	for face in _face_values:
		if _face_values[face] > 0:
			used_values.append(_face_values[face])
	
	for i in range(1, 7):
		var btn: Button = face_buttons_container.get_node_or_null("Value" + str(i))
		if not btn:
			continue
		
		if i in used_values:
			btn.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
			btn.disabled = false
		else:
			btn.remove_theme_color_override("font_color")

func set_initial_values(values: Dictionary) -> void:
	_face_values = values.duplicate()
	_update_dice_visuals()
