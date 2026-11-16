class_name Wave extends MultiMeshInstance3D

func _ready():
	var count = multimesh.instance_count
	
	for i in range(count):
		# 1. Gera uma posição aleatória
		var pos = Vector3(randf_range(-2, 2), 5, randf_range(-2, 2))
		var transform = Transform3D().translated(pos)
		
		# 2. Rotaciona a instância aleatoriamente no eixo Y (opcional)
		var random_rotation = randf_range(0, PI * 2)
		transform = transform.rotated(Vector3.UP, random_rotation)
		
		multimesh.set_instance_transform(i, transform)
		
		# 3. Define um tempo aleatório para o INSTANCE_CUSTOM.x do shader
		var random_time_offset = randf_range(0.0, 10.0)
		
		# O Godot espera um tipo Color() para custom data no GDScript
		multimesh.set_instance_custom_data(i, Color(random_time_offset, 0, 0, 0))
