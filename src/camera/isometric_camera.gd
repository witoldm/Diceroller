extends Camera3D
class_name IsometricCamera

@export var move_speed: float = 10.0
@export var zoom_speed: float = 2.0
@export var min_zoom: float = 5.0
@export var max_zoom: float = 25.0

var _target_position: Vector3 = Vector3.ZERO
var _camera_offset: Vector3

func _ready() -> void:
	_camera_offset = global_position
	_target_position = Vector3.ZERO

func _process(delta: float) -> void:
	_handle_input(delta)
	_update_position()

func _handle_input(delta: float) -> void:
	var input_dir := Vector2.ZERO
	
	if Input.is_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"):
		input_dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"):
		input_dir.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		input_dir.x += 1
	
	if input_dir != Vector2.ZERO:
		input_dir = input_dir.normalized()
		var move := Vector3(
			input_dir.x + input_dir.y,
			0,
			input_dir.y - input_dir.x
		).normalized()
		_target_position += move * move_speed * delta

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			size = clamp(size - zoom_speed, min_zoom, max_zoom)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			size = clamp(size + zoom_speed, min_zoom, max_zoom)

func _update_position() -> void:
	global_position = _target_position + _camera_offset

func follow_target(target: Vector3) -> void:
	_target_position = target
