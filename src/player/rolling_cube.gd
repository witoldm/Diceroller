extends Node3D
class_name RollingCube

signal destination_reached(grid_pos: Vector2i)
signal rolled(top_value: int, total_score: int)

@export var roll_duration: float = 0.15
@export var cube_size: float = 0.9

@export_group("Audio")
@export var roll_sound: AudioStream
@export var roll_volume_db: float = 0.0
@export var roll_pitch_variation: float = 0.1

var current_grid_pos: Vector2i = Vector2i.ZERO
var target_grid_pos: Vector2i = Vector2i.ZERO
var is_rolling: bool = false

var total_score: int = 0
var roll_count: int = 0

var _face_values: Dictionary = {
	"top": 1,
	"bottom": 6,
	"front": 2,
	"back": 5,
	"left": 3,
	"right": 4
}

var _path: Array[Vector2i] = []
var _cube_mesh: Node3D
var _dice_material: ShaderMaterial
var _audio_player: AudioStreamPlayer3D

var check_play_roll_sound: Callable

var _roll_time: float = 0.0
var _start_pos: Vector3
var _end_pos: Vector3
var _start_basis: Basis
var _target_basis: Basis
var _roll_axis_local: Vector3

func _ready() -> void:
	_setup_cube()
	_setup_audio()
	position = _grid_to_world(current_grid_pos)

func _setup_cube() -> void:
	_cube_mesh = Node3D.new()
	add_child(_cube_mesh)
	
	var dice_scene: PackedScene = load("res://assets/models/dice_cube.glb")
	var dice_instance: Node3D = dice_scene.instantiate()
	
	dice_instance.scale = Vector3(cube_size, cube_size, cube_size)
	
	var mesh_inst := _find_mesh_instance(dice_instance)
	if mesh_inst:
		_dice_material = ShaderMaterial.new()
		_dice_material.shader = load("res://assets/shaders/dice_faces.gdshader")
		_dice_material.set_shader_parameter("albedo_texture", load("res://assets/textures/dice_albedo.png"))
		_dice_material.set_shader_parameter("top_value", 1)
		_dice_material.set_shader_parameter("bottom_value", 6)
		_dice_material.set_shader_parameter("front_value", 2)
		_dice_material.set_shader_parameter("back_value", 5)
		_dice_material.set_shader_parameter("left_value", 3)
		_dice_material.set_shader_parameter("right_value", 4)
		_dice_material.set_shader_parameter("uv_scale", 3.0)
		mesh_inst.material_override = _dice_material
	else:
		push_warning("Could not find MeshInstance3D in dice model")
	
	_cube_mesh.add_child(dice_instance)

func _setup_audio() -> void:
	_audio_player = AudioStreamPlayer3D.new()
	_audio_player.volume_db = roll_volume_db
	_audio_player.max_distance = 20.0
	add_child(_audio_player)

func _play_roll_sound() -> void:
	if roll_sound and _audio_player:
		_audio_player.stream = roll_sound
		_audio_player.pitch_scale = 1.0 + randf_range(-roll_pitch_variation, roll_pitch_variation)
		_audio_player.play()

func _find_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		var found := _find_mesh_instance(child)
		if found:
			return found
	return null

func _grid_to_world(grid_pos: Vector2i) -> Vector3:
	return Vector3(grid_pos.x, cube_size / 2.0, grid_pos.y)

func _process(delta: float) -> void:
	if is_rolling:
		_update_roll(delta)
	elif _path.size() > 0:
		_start_roll_to_next()

func move_to(grid_pos: Vector2i) -> void:
	target_grid_pos = grid_pos
	_path = _calculate_path(current_grid_pos, grid_pos)

func _calculate_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	var current := from
	
	while current.x != to.x:
		current.x += 1 if current.x < to.x else -1
		path.append(current)
	
	while current.y != to.y:
		current.y += 1 if current.y < to.y else -1
		path.append(current)
	
	return path

func _start_roll_to_next() -> void:
	if _path.size() == 0:
		return
	
	var next_grid: Vector2i = _path.pop_front() as Vector2i
	var move_dir := next_grid - current_grid_pos
	
	_start_pos = _grid_to_world(current_grid_pos)
	_end_pos = _grid_to_world(next_grid)
	
	_start_basis = _cube_mesh.transform.basis
	
	var world_axis: Vector3
	var angle: float = PI / 2.0
	
	if move_dir.x > 0:
		world_axis = Vector3(0, 0, -1)
	elif move_dir.x < 0:
		world_axis = Vector3(0, 0, 1)
	elif move_dir.y > 0:
		world_axis = Vector3(1, 0, 0)
	else:
		world_axis = Vector3(-1, 0, 0)
	
	var rotation_basis := Basis(world_axis, angle)
	_target_basis = rotation_basis * _start_basis
	
	current_grid_pos = next_grid
	_roll_time = 0.0
	is_rolling = true

func _update_roll(delta: float) -> void:
	_roll_time += delta
	var t: float = clamp(_roll_time / roll_duration, 0.0, 1.0)
	
	var ease_t: float = t * t * (3.0 - 2.0 * t)
	
	position = _start_pos.lerp(_end_pos, ease_t)
	
	position.y += sin(t * PI) * 0.12
	
	var start_quat := Quaternion(_start_basis)
	var target_quat := Quaternion(_target_basis)
	var current_quat := start_quat.slerp(target_quat, ease_t)
	
	_cube_mesh.transform.basis = Basis(current_quat)
	
	if t >= 1.0:
		_finish_roll()

func _finish_roll() -> void:
	is_rolling = false
	position = _end_pos
	_cube_mesh.transform.basis = _target_basis
	
	roll_count += 1
	var top_value := get_top_face_value()
	total_score += top_value
	
	var is_last_step := _path.size() == 0
	var should_play := true
	if is_last_step and check_play_roll_sound.is_valid():
		should_play = check_play_roll_sound.call(current_grid_pos, top_value)
	
	if should_play:
		_play_roll_sound()
	
	rolled.emit(top_value, total_score)
	print("Roll #", roll_count, ": top = ", top_value, ", total = ", total_score)
	
	if _path.size() == 0:
		destination_reached.emit(current_grid_pos)

func set_face_value(face: String, value: int) -> void:
	if _dice_material:
		_dice_material.set_shader_parameter(face + "_value", clampi(value, 1, 6))

func set_all_faces(top: int, bottom: int, front: int, back: int, left: int, right: int) -> void:
	_face_values["top"] = clampi(top, 1, 6)
	_face_values["bottom"] = clampi(bottom, 1, 6)
	_face_values["front"] = clampi(front, 1, 6)
	_face_values["back"] = clampi(back, 1, 6)
	_face_values["left"] = clampi(left, 1, 6)
	_face_values["right"] = clampi(right, 1, 6)
	
	if _dice_material:
		_dice_material.set_shader_parameter("top_value", _face_values["top"])
		_dice_material.set_shader_parameter("bottom_value", _face_values["bottom"])
		_dice_material.set_shader_parameter("front_value", _face_values["front"])
		_dice_material.set_shader_parameter("back_value", _face_values["back"])
		_dice_material.set_shader_parameter("left_value", _face_values["left"])
		_dice_material.set_shader_parameter("right_value", _face_values["right"])

func get_face_values() -> Dictionary:
	return {
		"top": _dice_material.get_shader_parameter("top_value") if _dice_material else 1,
		"bottom": _dice_material.get_shader_parameter("bottom_value") if _dice_material else 6,
		"front": _dice_material.get_shader_parameter("front_value") if _dice_material else 2,
		"back": _dice_material.get_shader_parameter("back_value") if _dice_material else 5,
		"left": _dice_material.get_shader_parameter("left_value") if _dice_material else 3,
		"right": _dice_material.get_shader_parameter("right_value") if _dice_material else 4,
	}

func get_top_face_value() -> int:
	var face_name := _get_top_face_name()
	return _face_values.get(face_name, 1)

func _get_top_face_name() -> String:
	var world_up := Vector3.UP
	
	var basis: Basis = _cube_mesh.transform.basis
	
	var local_up := basis.y
	var local_down := -basis.y
	var local_right := basis.x
	var local_left := -basis.x
	var local_back := basis.z
	var local_front := -basis.z
	
	var directions := {
		"top": local_up.dot(world_up),
		"bottom": local_down.dot(world_up),
		"right": local_right.dot(world_up),
		"left": local_left.dot(world_up),
		"back": local_back.dot(world_up),
		"front": local_front.dot(world_up),
	}
	
	var best_face := "top"
	var best_dot := -2.0
	for face_name: String in directions:
		if directions[face_name] > best_dot:
			best_dot = directions[face_name]
			best_face = face_name
	
	return best_face

func reset_score() -> void:
	total_score = 0
	roll_count = 0
