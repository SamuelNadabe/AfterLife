class_name WalkerLookState extends WalkerState

enum LookMode {
	MOVE,
	FREE,
	TARGET,
}

@export var look_mode: LookMode = LookMode.MOVE
@export var turn_speed: float = 10.0
@export var target_point: Vector3

func can_next_state() -> bool:
	return true
	
func _tick(delta: float) -> void:
	match look_mode:
		LookMode.MOVE: _handle_move_look()
		LookMode.TARGET: _handle_target_look()
		LookMode.FREE: pass
	walker.look(turn_speed, delta)

func _handle_move_look() -> void:
	var look_dir :Vector3 = walker.move_direction
	look_dir.y = 0.0
	
	# Só atualiza a direção se ele estiver se movendo (evita vetor 0,0,0)
	if look_dir.length_squared() > 0.001:
		walker.look_direction = look_dir.normalized()

func _handle_target_look() -> void:
	var look_dir := walker.global_position.direction_to(target_point)
	
	# Zera o Y para que ele gire apenas para os lados, sem tombar para cima/baixo
	look_dir.y = 0.0 
	
	if look_dir.length_squared() > 0.001:
		walker.look_direction = look_dir.normalized()
