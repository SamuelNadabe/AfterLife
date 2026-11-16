class_name A extends Node
#class_name Walker extends CharacterBody3D
#
#@export var anim: AnimationTree
#
#var move_direction := Vector3.ZERO
#var look_direction := Vector3.ZERO
#
#func _ready() -> void:
	#floor_stop_on_slope  = true
	#floor_constant_speed = true
	#floor_snap_length    = 0.3
	#floor_max_angle      = deg_to_rad(50.0)
#
#func _physics_process(_delta: float) -> void:
	#move_and_slide()
#
#func look(turn_speed: float, delta: float) -> void:
	#if look_direction.is_zero_approx(): return
	#
	#var dir := look_direction.normalized()
	#dir.y = 0.0
	#
	#if dir.is_zero_approx(): return
	#
	#var target_basis := Basis.looking_at(dir, Vector3.UP)
	#basis = basis.slerp(target_basis, turn_speed * delta)
#
#func move(move_force: float, delta: float) -> void:
	#if move_direction.is_zero_approx(): return
	#var dir := move_direction.normalized()
	#dir.y = 0
	#apply_force(dir * move_force, delta)
#
#func apply_force(force: Vector3, delta: float) -> void:
	#velocity += force * delta
#
#func apply_damp(damp: Vector3) -> void:
	#velocity -= velocity * damp * get_physics_process_delta_time()
