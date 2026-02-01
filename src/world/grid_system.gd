extends Node3D
class_name GridSystem

signal tile_clicked(grid_pos: Vector2i)

@export var grid_size: Vector2i = Vector2i(10, 10)
@export var tile_size: float = 1.0

@export_group("Wave Effect")
@export var wave_speed: float = 8.0
@export var wave_height: float = 0.15
@export var wave_duration: float = 0.4
@export var wave_falloff: float = 0.8
@export var wave_color: Color = Color(0.5, 0.75, 0.9, 1.0)
@export var wave_color_intensity: float = 0.6

@export_group("Highlight")
@export var highlight_color: Color = Color(0.9, 0.85, 0.4, 1.0)
@export var highlight_pulse_speed: float = 3.0

@export_group("Weight Effect")
@export var weight_depth: float = 0.08
@export var weight_radius: float = 1.5
@export var weight_spring: float = 12.0

var _tiles: Dictionary = {}
var _tile_base_colors: Dictionary = {}
var _tile_base_y: float = -0.05

var _highlighted_tile: Vector2i = Vector2i(-1, -1)
var _highlight_time: float = 0.0

var _wave_origin: Vector2i = Vector2i(-1, -1)
var _wave_start_time: float = 0.0
var _wave_active: bool = false
var _wave_intensity: float = 1.0

var _weight_world_pos: Vector3 = Vector3.ZERO
var _weight_active: bool = false
var _tile_current_y: Dictionary = {}

var _target_tile: Vector2i = Vector2i(-1, -1)
var _target_value: int = 0
var _target_sprite: Sprite3D = null

func _ready() -> void:
	_generate_grid()

func _process(delta: float) -> void:
	_update_highlight(delta)
	_update_wave(delta)
	_update_weight(delta)

func _generate_grid() -> void:
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(tile_size * 0.95, 0.1, tile_size * 0.95)
	
	for x in range(grid_size.x):
		for z in range(grid_size.y):
			var tile := MeshInstance3D.new()
			tile.mesh = tile_mesh
			
			var mat := StandardMaterial3D.new()
			var base_color: Color
			if (x + z) % 2 == 0:
				base_color = Color(0.35, 0.55, 0.3)
			else:
				base_color = Color(0.25, 0.45, 0.2)
			mat.albedo_color = base_color
			tile.material_override = mat
			
			var world_pos := grid_to_world(Vector2i(x, z))
			tile.position = world_pos
			tile.position.y = _tile_base_y
			
			add_child(tile)
			_tiles[Vector2i(x, z)] = tile
			_tile_base_colors[Vector2i(x, z)] = base_color
			_tile_current_y[Vector2i(x, z)] = _tile_base_y

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var grid_pos := get_grid_pos_from_mouse(event.position)
			if grid_pos != Vector2i(-1, -1):
				set_highlight(grid_pos)
				tile_clicked.emit(grid_pos)

func set_highlight(grid_pos: Vector2i) -> void:
	if _highlighted_tile != Vector2i(-1, -1) and _tiles.has(_highlighted_tile):
		_reset_tile_color(_highlighted_tile)
	
	_highlighted_tile = grid_pos
	_highlight_time = 0.0

func clear_highlight() -> void:
	if _highlighted_tile != Vector2i(-1, -1) and _tiles.has(_highlighted_tile):
		_reset_tile_color(_highlighted_tile)
	_highlighted_tile = Vector2i(-1, -1)

func _update_highlight(delta: float) -> void:
	if _highlighted_tile == Vector2i(-1, -1):
		return
	
	if not _tiles.has(_highlighted_tile):
		return
	
	_highlight_time += delta
	
	var tile: MeshInstance3D = _tiles[_highlighted_tile]
	var mat: StandardMaterial3D = tile.material_override
	
	var pulse: float = (sin(_highlight_time * highlight_pulse_speed) + 1.0) / 2.0
	var base_color: Color = _tile_base_colors[_highlighted_tile]
	mat.albedo_color = base_color.lerp(highlight_color, 0.5 + pulse * 0.3)

func _reset_tile_color(grid_pos: Vector2i) -> void:
	if _tiles.has(grid_pos) and _tile_base_colors.has(grid_pos):
		var tile: MeshInstance3D = _tiles[grid_pos]
		var mat: StandardMaterial3D = tile.material_override
		mat.albedo_color = _tile_base_colors[grid_pos]

func start_wave(origin: Vector2i, intensity: float = 1.0) -> void:
	_wave_origin = origin
	_wave_start_time = 0.0
	_wave_intensity = intensity
	_wave_active = true

func _update_wave(delta: float) -> void:
	if not _wave_active:
		return
	
	_wave_start_time += delta
	
	var any_tile_moving := false
	
	for grid_pos: Vector2i in _tiles.keys():
		var tile: MeshInstance3D = _tiles[grid_pos]
		var mat: StandardMaterial3D = tile.material_override
		var base_color: Color = _tile_base_colors[grid_pos]
		
		var distance: float = Vector2(
			grid_pos.x - _wave_origin.x, 
			grid_pos.y - _wave_origin.y
		).length()
		
		var wave_arrival_time: float = distance / wave_speed
		
		var local_time: float = _wave_start_time - wave_arrival_time
		
		if local_time > 0.0 and local_time < wave_duration * _wave_intensity:
			any_tile_moving = true
			
			var strength: float = exp(-distance * wave_falloff * 0.3) * _wave_intensity
			
			var adjusted_duration: float = wave_duration * _wave_intensity
			var wave_progress: float = local_time / adjusted_duration
			var bounce: float = sin(wave_progress * PI) * wave_height * strength
			
			tile.position.y = _tile_base_y + bounce
			
			var color_strength: float = sin(wave_progress * PI) * strength * wave_color_intensity
			mat.albedo_color = base_color.lerp(wave_color, clampf(color_strength, 0.0, 1.0))
		else:
			tile.position.y = _tile_base_y
			if grid_pos != _highlighted_tile:
				mat.albedo_color = base_color
	
	if not any_tile_moving and _wave_start_time > (grid_size.x + grid_size.y) / wave_speed + wave_duration:
		_wave_active = false

func set_weight_position(world_pos: Vector3) -> void:
	_weight_world_pos = world_pos
	_weight_active = true

func clear_weight() -> void:
	_weight_active = false

func _update_weight(delta: float) -> void:
	for grid_pos: Vector2i in _tiles.keys():
		var tile: MeshInstance3D = _tiles[grid_pos]
		var tile_world: Vector3 = grid_to_world(grid_pos)
		
		var target_y: float = _tile_base_y
		
		if _weight_active:
			var dist: float = Vector2(
				tile_world.x - _weight_world_pos.x,
				tile_world.z - _weight_world_pos.z
			).length()
			
			if dist < weight_radius:
				var influence: float = 1.0 - smoothstep(0.0, weight_radius, dist)
				target_y = _tile_base_y - weight_depth * influence
		
		var current_y: float = _tile_current_y[grid_pos]
		var new_y: float = lerp(current_y, target_y, weight_spring * delta)
		
		_tile_current_y[grid_pos] = new_y
		
		if not _wave_active:
			tile.position.y = new_y

func set_target_tile(grid_pos: Vector2i, required_value: int) -> void:
	clear_target_tile()
	
	_target_tile = grid_pos
	_target_value = required_value
	
	_target_sprite = Sprite3D.new()
	_target_sprite.texture = _create_target_texture(required_value)
	_target_sprite.pixel_size = 0.01
	_target_sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	
	var world_pos := grid_to_world(grid_pos)
	_target_sprite.position = world_pos + Vector3(0, 0.1, 0)
	_target_sprite.rotation_degrees = Vector3(-90, 0, 0)
	_target_sprite.scale = Vector3(0.8, 0.8, 0.8)
	
	add_child(_target_sprite)
	
	if _tiles.has(grid_pos):
		var tile: MeshInstance3D = _tiles[grid_pos]
		var mat: StandardMaterial3D = tile.material_override
		mat.albedo_color = Color(0.8, 0.6, 0.2)

func clear_target_tile() -> void:
	if _target_sprite:
		_target_sprite.queue_free()
		_target_sprite = null
	
	if _tiles.has(_target_tile) and _tile_base_colors.has(_target_tile):
		var tile: MeshInstance3D = _tiles[_target_tile]
		var mat: StandardMaterial3D = tile.material_override
		mat.albedo_color = _tile_base_colors[_target_tile]
	
	_target_tile = Vector2i(-1, -1)
	_target_value = 0

func _create_target_texture(value: int) -> Texture2D:
	var atlas: Texture2D = load("res://assets/textures/dice_albedo.png")
	
	var atlas_tex := AtlasTexture.new()
	atlas_tex.atlas = atlas
	
	var tex_height := atlas.get_height() / 6.0
	var tex_width := atlas.get_width()
	atlas_tex.region = Rect2(0, (value - 1) * tex_height, tex_width, tex_height)
	
	return atlas_tex

func get_grid_pos_from_mouse(mouse_pos: Vector2) -> Vector2i:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return Vector2i(-1, -1)
	
	var from := camera.project_ray_origin(mouse_pos)
	var dir := camera.project_ray_normal(mouse_pos)
	
	var plane := Plane(Vector3.UP, 0)
	var intersection: Variant = plane.intersects_ray(from, dir)
	
	if intersection != null:
		return world_to_grid(intersection)
	
	return Vector2i(-1, -1)

func world_to_grid(world_pos: Vector3) -> Vector2i:
	var gx := int(floor(world_pos.x / tile_size + 0.5))
	var gz := int(floor(world_pos.z / tile_size + 0.5))
	
	if gx >= 0 and gx < grid_size.x and gz >= 0 and gz < grid_size.y:
		return Vector2i(gx, gz)
	return Vector2i(-1, -1)

func grid_to_world(grid_pos: Vector2i) -> Vector3:
	return Vector3(
		grid_pos.x * tile_size,
		0,
		grid_pos.y * tile_size
	)

func is_valid_pos(grid_pos: Vector2i) -> bool:
	return grid_pos.x >= 0 and grid_pos.x < grid_size.x and \
		   grid_pos.y >= 0 and grid_pos.y < grid_size.y
