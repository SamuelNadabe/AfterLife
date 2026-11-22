class_name AirborneState extends WalkerState

@export var gravity_damp: Vector3 = Vector3(10, 0, 10)

func can_next_state() -> bool:
	return not walker.is_on_floor()
	
func _enable_state() -> void:
	if walker and walker.anim:
		walker.anim.set('parameters/conditions/is_fall', true)
	
func _disable_state() -> void:
	if walker and walker.anim:
		walker.anim.set('parameters/conditions/is_fall', false)

func _tick(_delta: float) -> void:
	# walker.apply_force(walker.global_basis.y * walker.get_gravity())
	walker.apply_damp(gravity_damp)
