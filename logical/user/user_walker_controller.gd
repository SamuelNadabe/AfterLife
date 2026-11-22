class_name UserWalkerController extends Node

@export var camera_rotate_speed : float = 30
@export var backpack            : Backpack
@export var camera              : OrbitalCamera
@export var walker              : Walker

static var FIX_MOUSE_POS: Vector2

func _input(_event: InputEvent) -> void:
	if not get_parent().is_multiplayer_authority(): return
	
	if walker:
		walker.MoveDirection.x = Input.get_axis('move_left', 'move_right')
		walker.MoveDirection.y = int(Input.is_action_pressed('jump'))
		walker.MoveDirection.z = Input.get_axis('move_forward', 'move_back')
		walker.MoveDirection = walker.MoveDirection.rotated(Vector3.UP, deg_to_rad(camera.angle.y))
		
	if backpack:
		backpack.item_idx += Input.get_axis('back_item', 'next_item')
	
	if Input.is_action_pressed('rotate_camera'):
		if _event is InputEventMouseMotion:
				camera.angle.y -= (_event.relative.x + _event.relative.y) * camera_rotate_speed * 0.05 * get_process_delta_time()
	
func _process(delta: float) -> void:
	if not get_parent().is_multiplayer_authority(): return
	
	if Input.is_action_just_pressed('rotate_camera'):
		FIX_MOUSE_POS = get_viewport().get_mouse_position()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif Input.is_action_just_released('rotate_camera'):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Input.warp_mouse(FIX_MOUSE_POS)
		
	if camera and walker:
		RenderingServer.global_shader_parameter_set("player_position", walker.global_position)
		RenderingServer.global_shader_parameter_set("camera_position", camera.global_position)
	
	if camera:
		camera.angle.y += Input.get_axis('rotate_camera_left', 'rotate_camera_right') * camera_rotate_speed * delta
