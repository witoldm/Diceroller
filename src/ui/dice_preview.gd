extends Node3D
class_name DicePreview

signal face_clicked(face_name: String)

@export var levitate_amplitude: float = 0.1
@export var levitate_speed: float = 2.0
@export var idle_rotation_speed: float = 0.1

var _dice_mesh: Node3D
var _dice_material: ShaderMaterial
var _highlighted_face: String = ""
var _base_y: float = 0.0
var _time: float = 0.0

var _face_values: Dictionary = {
	"top": 1, "bottom": 6,
	"front": 2, "back": 5,
	"left": 3, "right": 4
}

func _ready() -> void:
	_setup_dice()
	_base_y = position.y

func _setup_dice() -> void:
	_dice_mesh = Node3D.new()
	add_child(_dice_mesh)
	
	var dice_scene: PackedScene = load("res://assets/models/dice_cube.glb")
	var dice_instance: Node3D = dice_scene.instantiate()
	
	var mesh_inst := _find_mesh_instance(dice_instance)
	if mesh_inst:
		_dice_material = ShaderMaterial.new()
		_dice_material.shader = load("res://assets/shaders/dice_faces.gdshader")
		_dice_material.set_shader_parameter("albedo_texture", load("res://assets/textures/dice_albedo.png"))
		_dice_material.set_shader_parameter("uv_scale", 3.0)
		_update_shader_values()
		mesh_inst.material_override = _dice_material
	
	_dice_mesh.add_child(dice_instance)

func _process(delta: float) -> void:
	_time += delta
	
	position.y = _base_y + sin(_time * levitate_speed) * levitate_amplitude

func _normal_to_face_name(normal: Vector3) -> String:
	if not _dice_mesh:
		return "top"
	
	var local_normal := _dice_mesh.global_transform.basis.inverse() * normal
	local_normal = local_normal.normalized()
	
	var abs_n := local_normal.abs()
	
	if abs_n.y > abs_n.x and abs_n.y > abs_n.z:
		return "top" if local_normal.y > 0 else "bottom"
	elif abs_n.x > abs_n.z:
		return "right" if local_normal.x > 0 else "left"
	else:
		return "back" if local_normal.z > 0 else "front"

func rotate_dice(axis: Vector3, angle: float) -> void:
	if _dice_mesh:
		var rotation_basis := Basis(axis, angle)
		_dice_mesh.transform.basis = rotation_basis * _dice_mesh.transform.basis

func set_rotation_basis(basis: Basis) -> void:
	if _dice_mesh:
		_dice_mesh.transform.basis = basis

func set_face_values(values: Dictionary) -> void:
	_face_values = values.duplicate()
	_update_shader_values()

func _update_shader_values() -> void:
	if not _dice_material:
		return
	
	_dice_material.set_shader_parameter("top_value", _face_values.get("top", 1))
	_dice_material.set_shader_parameter("bottom_value", _face_values.get("bottom", 6))
	_dice_material.set_shader_parameter("front_value", _face_values.get("front", 2))
	_dice_material.set_shader_parameter("back_value", _face_values.get("back", 5))
	_dice_material.set_shader_parameter("left_value", _face_values.get("left", 3))
	_dice_material.set_shader_parameter("right_value", _face_values.get("right", 4))

func highlight_face(face_name: String) -> void:
	_highlighted_face = face_name

func clear_highlight() -> void:
	_highlighted_face = ""

func get_current_basis() -> Basis:
	return _dice_mesh.transform.basis if _dice_mesh else Basis.IDENTITY

func _find_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node
	for child in node.get_children():
		var found := _find_mesh_instance(child)
		if found:
			return found
	return null
