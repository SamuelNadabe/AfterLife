class_name Test extends Node

@export var flow: VoxelFlowField3D
@export var walker: Node3D # Supondo que Walker estende Node3D/CharacterBody3D
@export var tick_rate: float = 1 # Atualiza a cada 0.25 segundos (4x por segundo)

var _time_passed: float = 0.0
var _last_grid_pos: Vector3i

func _ready() -> void:
	# Força a primeira atualização assim que o jogo começa
	_last_grid_pos = _get_grid_position(walker.global_position)
	_update_flow_field(_last_grid_pos, true)

func _process(delta: float) -> void:
	# Acumula o tempo para criar o "Tick"
	_time_passed += delta
	
	if _time_passed >= tick_rate:
		_time_passed = 0.0 # Reseta o timer
		_tick()

func _tick() -> void:
	var current_grid_pos = _get_grid_position(walker.global_position)
	
	# Só recalcula se o walker tiver se movido para um Voxel diferente
	if current_grid_pos != _last_grid_pos:
		
		# Como a "janela" do mapa segue o walker, precisamos refazer o Extract também.
		_update_flow_field(current_grid_pos, true) 
		
		_last_grid_pos = current_grid_pos

func _update_flow_field(grid_pos: Vector3i, update_surfaces: bool = false) -> void:
	if update_surfaces:
		flow.ExtractWalkableSurfaces(grid_pos)
		
	flow.GenerateIntegrationField(grid_pos)
	flow.GenerateFlowField()
	
	# Pinta as setinhas no chão apenas depois de calcular tudo
	flow.UpdateDebugVisuals()

# Helper para converter Vector3 (mundo real) em Vector3i (coordenada do voxel)
func _get_grid_position(pos: Vector3) -> Vector3i:
	return Vector3i(
		round(pos.x),
		round(pos.y),
		round(pos.z)
	)
