extends Node

@export_group("Audio")
@export var win_sound: AudioStream
@export var win_volume_db: float = 0.0

var grid_system: GridSystem
var rolling_cube: RollingCube
var camera: IsometricCamera
var _win_audio_player: AudioStreamPlayer

var _game_mode: String = ""
var _target_tile: Vector2i = Vector2i(-1, -1)
var _required_top_value: int = 0
var _game_won: bool = false

func _ready() -> void:
	print("Game starting...")
	
	grid_system = get_parent().get_node_or_null("GridSystem")
	rolling_cube = get_parent().get_node_or_null("RollingCube")
	camera = get_parent().get_node_or_null("IsometricCamera")
	
	if grid_system and rolling_cube:
		grid_system.tile_clicked.connect(_on_tile_clicked)
		rolling_cube.destination_reached.connect(_on_destination_reached)
		rolling_cube.check_play_roll_sound = _should_play_roll_sound
		print("Systems connected")
	else:
		push_error("Could not find GridSystem or RollingCube")
	
	if camera and grid_system:
		_center_camera_on_grid.call_deferred()
	
	_win_audio_player = AudioStreamPlayer.new()
	_win_audio_player.volume_db = win_volume_db
	add_child(_win_audio_player)

func _process(_delta: float) -> void:
	if rolling_cube and grid_system:
		grid_system.set_weight_position(rolling_cube.global_position)

func start_top_value_mode() -> void:
	_game_mode = "top_value"
	_game_won = false
	
	var start_pos := rolling_cube.current_grid_pos if rolling_cube else Vector2i.ZERO
	_target_tile = _get_random_tile_except(start_pos)
	
	_required_top_value = randi_range(1, 6)
	
	print("TOP VALUE MODE: reach ", _target_tile, " with ", _required_top_value, " on top")
	
	if grid_system:
		grid_system.set_target_tile(_target_tile, _required_top_value)

func _center_camera_on_grid() -> void:
	var grid_center := _get_grid_center()
	camera.follow_target(grid_center)
	print("Camera centered on grid: ", grid_center)

func _should_play_roll_sound(grid_pos: Vector2i, top_value: int) -> bool:
	if _game_mode == "top_value" and grid_pos == _target_tile and top_value == _required_top_value:
		return false
	return true

func _get_grid_center() -> Vector3:
	if not grid_system:
		return Vector3.ZERO
	var center_x := (grid_system.grid_size.x - 1) * grid_system.tile_size / 2.0
	var center_z := (grid_system.grid_size.y - 1) * grid_system.tile_size / 2.0
	return Vector3(center_x, 0, center_z)

func _get_random_tile_except(exclude: Vector2i) -> Vector2i:
	if not grid_system:
		return Vector2i(5, 5)
	
	var attempts := 0
	var pos := exclude
	while pos == exclude and attempts < 100:
		pos = Vector2i(
			randi_range(0, grid_system.grid_size.x - 1),
			randi_range(0, grid_system.grid_size.y - 1)
		)
		attempts += 1
	return pos

func _on_tile_clicked(grid_pos: Vector2i) -> void:
	if _game_won:
		return
	
	print("Tile clicked: ", grid_pos)
	if rolling_cube and grid_system.is_valid_pos(grid_pos):
		rolling_cube.move_to(grid_pos)

func _on_destination_reached(grid_pos: Vector2i) -> void:
	print("Destination reached: ", grid_pos)
	if grid_system:
		grid_system.clear_highlight()
		grid_system.start_wave(grid_pos)
	
	if _game_mode == "top_value":
		_check_top_value_win(grid_pos)

func _check_top_value_win(grid_pos: Vector2i) -> void:
	if grid_pos != _target_tile:
		return
	
	var top_value := rolling_cube.get_top_face_value()
	print("On target! Top value: ", top_value, " Required: ", _required_top_value)
	
	if top_value == _required_top_value:
		_game_won = true
		print("YOU WIN!")
		_show_win_screen()
	else:
		print("Wrong value on top. Try again!")

func _show_win_screen() -> void:
	if grid_system:
		grid_system.start_wave(_target_tile, 2.5)
	
	if win_sound and _win_audio_player:
		_win_audio_player.stream = win_sound
		_win_audio_player.play()
	
	await get_tree().create_timer(0.5).timeout
	
	var win_screen: WinScreen = preload("res://scenes/win_screen.tscn").instantiate()
	win_screen.play_again_pressed.connect(_on_play_again)
	win_screen.return_to_menu_pressed.connect(_on_return_to_menu)
	get_tree().root.add_child(win_screen)

func _on_play_again() -> void:
	_randomize_dice()
	
	if rolling_cube:
		rolling_cube.current_grid_pos = Vector2i.ZERO
		rolling_cube.position = Vector3(0, rolling_cube.cube_size / 2.0, 0)
		rolling_cube._cube_mesh.transform.basis = Basis.IDENTITY
		rolling_cube.reset_score()
	
	start_top_value_mode()

func _on_return_to_menu() -> void:
	var main_scene := get_parent()
	main_scene.queue_free()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _randomize_dice() -> void:
	if not rolling_cube:
		return
	
	var values := [1, 2, 3, 4, 5, 6]
	values.shuffle()
	
	rolling_cube.set_all_faces(
		values[0], values[1], values[2],
		values[3], values[4], values[5]
	)
